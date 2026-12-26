// STM32 boards without a debug probe. Every STM32 holds a loader made by ST, which starts when BOOT0 is
// high at a reset. It talks over a serial line (ST AN3155, pins in AN2606) or, on many chips, over USB (DFU).
// This file never sends "Readout Unprotect" (0x92): that would erase the chip.
import { SerialPort } from 'serialport';

export interface Link { write(d: Buffer): Promise<void>; /** Exactly n bytes, or fewer when the time is over. */ read(n: number, ms: number): Promise<Buffer>; clear(): void; close(): Promise<void> }
type Log = (t: string, e: boolean) => void;
const ACK = 0x79, NACK = 0x1f, BLOCK = 256;
const xor = (d: Buffer) => d.reduce((a, b) => a ^ b, 0);

export async function openLink(path: string, baudRate = 115200, parity: 'even' | 'none' = 'even'): Promise<Link> {
  const port = new SerialPort({ path, baudRate, dataBits: 8, parity, stopBits: 1, autoOpen: false });
  await new Promise<void>((ok, fail) => port.open((e) => (e ? fail(e) : ok())));
  let have = Buffer.alloc(0), wake = () => {};
  port.on('data', (d: Buffer) => { have = Buffer.concat([have, d]); wake(); }); port.on('error', () => wake()); port.on('close', () => wake());
  return {
    write: (d) => new Promise((ok, fail) => port.write(d, (e) => (e ? fail(e) : ok()))),
    async read(n, ms) {
      const end = Date.now() + ms;
      while (have.length < n && port.isOpen) { const left = end - Date.now(); if (left <= 0) break; await new Promise<void>((ok) => { const t = setTimeout(ok, left); wake = () => { clearTimeout(t); ok(); }; }); }
      const r = have.subarray(0, n); have = have.subarray(r.length); return r;
    },
    clear() { have = Buffer.alloc(0); },
    close: () => (port.isOpen ? new Promise((ok) => port.close(() => ok())) : Promise.resolve()),
  };
}

export class Rom {
  private commands = new Set<number>();
  id = 0;
  constructor(private link: Link, private wait = 1000) {}
  private async ack(ms = this.wait): Promise<boolean> {
    const b = (await this.link.read(1, ms))[0];
    if (b === ACK) return true;
    if (b === NACK) { await this.link.read(1, 30); this.link.clear(); return false; } // Some chips answer with two.
    throw new Error('STM32_SILENT');
  }
  private async command(c: number): Promise<boolean> { await this.link.write(Buffer.from([c, c ^ 255])); return this.ack(); }
  private address(a: number): Buffer { const b = Buffer.alloc(5); b.writeUInt32BE(a >>> 0, 0); b[4] = xor(b.subarray(0, 4)); return b; }

  /** True when the loader of the chip answers. A chip that runs its own program does not. */
  async connect(): Promise<boolean> {
    for (let i = 0; i < 4; i++) {
      this.link.clear(); await this.link.write(Buffer.from([0x7f]));
      const a = await this.link.read(2, 300);
      // A second 0x7F is taken as a broken command when the loader is awake already: NACK is a yes, too.
      if (a.length === 1 && (a[0] === ACK || a[0] === NACK)) {
        try {
          if (!(await this.command(0))) continue;
          const n = (await this.link.read(1, this.wait))[0], list = await this.link.read(n + 1, this.wait); if (list.length !== n + 1 || !(await this.ack())) continue;
          this.commands = new Set(list.subarray(1));
          if (!this.commands.has(0x11)) continue;
          if (await this.command(2)) { const m = (await this.link.read(1, this.wait))[0], d = await this.link.read(m + 1, this.wait); if (d.length === m + 1 && await this.ack()) this.id = d.readUIntBE(0, d.length); }
          return true;
        } catch { /* Something else answered by chance. */ }
      }
    }
    return false;
  }
  /** Undefined: there is no memory at this address. */
  async read(at: number, n: number): Promise<Buffer | undefined> {
    if (!(await this.command(0x11))) throw new Error('READ_PROTECTED');
    await this.link.write(this.address(at)); if (!(await this.ack())) return undefined;
    await this.link.write(Buffer.from([n - 1, (n - 1) ^ 255])); if (!(await this.ack())) return undefined;
    const d = await this.link.read(n, this.wait + n); if (d.length !== n) throw new Error('STM32_SILENT');
    return d;
  }
  /** The whole flash. `known` is the size the board package names; the chip may have more. */
  async readAll(base: number, known: number, step: (done: number) => void = () => {}): Promise<Buffer> {
    const parts: Buffer[] = []; let n = 0;
    for (; n < 4 << 20; n += BLOCK) {
      let d: Buffer | undefined;
      try { d = await this.read(base + n, BLOCK) ?? await this.read(base + n, BLOCK); } catch (e) { if (known && n >= known && (e as Error).message === 'STM32_SILENT') break; throw e; }
      if (!d) break;
      parts.push(d); step(n + BLOCK);
    }
    if (!n) throw new Error('READ_EMPTY');
    return Buffer.concat(parts);
  }
  async writeAll(base: number, d: Buffer, step: (done: number) => void = () => {}): Promise<void> {
    // Everything that can be wrong is found before anything is erased.
    if (!isProgram(d, base)) throw new Error('STM32_NOT_PROGRAM');
    if (!(await this.read(base + Math.ceil(d.length / BLOCK) * BLOCK - BLOCK, 4))) throw new Error('STM32_SMALLER');
    const extended = this.commands.has(0x44);
    if (!(await this.command(extended ? 0x44 : 0x43))) throw new Error('STM32_WRITE');
    await this.link.write(Buffer.from(extended ? [0xff, 0xff, 0] : [0xff, 0])); if (!(await this.ack(120000))) throw new Error('STM32_WRITE');
    for (let i = 0; i < d.length; i += BLOCK) {
      const part = d.subarray(i, i + BLOCK), x = Buffer.alloc(Math.ceil(part.length / 4) * 4, 255); part.copy(x);
      if (x.every((b) => b === 255)) continue;
      if (!(await this.command(0x31))) throw new Error('STM32_WRITE');
      await this.link.write(this.address(base + i)); if (!(await this.ack())) throw new Error('STM32_WRITE');
      const body = Buffer.concat([Buffer.from([x.length - 1]), x]); await this.link.write(Buffer.concat([body, Buffer.from([xor(body)])])); if (!(await this.ack(5000))) throw new Error('STM32_WRITE');
      if (!(await this.read(base + i, x.length))?.equals(x)) throw new Error('STM32_VERIFY');
      step(i + BLOCK);
    }
    if (this.commands.has(0x21) && await this.command(0x21)) { await this.link.write(this.address(base)); await this.ack().catch(() => false); }
  }
}
/** A Cortex-M program starts with the top of its stack (RAM) and the address of its first instruction (flash, odd). */
export function isProgram(d: Buffer, base = 0x08000000): boolean {
  if (d.length < 8) return false;
  const sp = d.readUInt32LE(0), pc = d.readUInt32LE(4);
  return (sp >>> 28 === 2 || sp >>> 28 === 1) && pc % 2 === 1 && pc > base && pc < base + (4 << 20);
}
const progress = (log: Log, total: number) => { let last = -1; return (n: number) => { const p = total ? Math.min(100, Math.floor((n / total) * 10) * 10) : Math.floor(n / 65536); if (p !== last) { last = p; log(total ? `${p} %\n` : `${n >> 10} KB\n`, false); } }; };

/** Opens the loader on this port, or returns nothing when none answers. */
export async function findRom(port: string): Promise<{ rom: Rom; link: Link } | undefined> {
  const link = await openLink(port).catch(() => undefined); if (!link) return undefined;
  const rom = new Rom(link);
  try { if (await rom.connect()) return { rom, link }; } catch { /* No loader. */ }
  await link.close(); return undefined;
}
/** Flash size from the memory map a DFU loader reports, e.g. "@Internal Flash  /0x08000000/04*016Kg,01*064Kg". */
export function dfuFlash(list: string): { alt: number; base: number; size: number } | undefined {
  for (const l of list.split(/\r?\n/)) {
    if (!/\[0483:df11\]/i.test(l)) continue;
    const m = /alt=(\d+).*name="@Internal Flash\s*\/(0x[0-9a-f]+)\/([^"/]+)/i.exec(l); if (!m) continue;
    let size = 0; for (const s of m[3].matchAll(/(\d+)\*(\d+)\s*([ KM])[a-g]/gi)) size += Number(s[1]) * Number(s[2]) * (s[3] === 'K' ? 1024 : s[3] === 'M' ? 1 << 20 : 1);
    if (size) return { alt: Number(m[1]), base: Number(m[2]), size };
  }
  return undefined;
}

const OWN_USB = /^0x0483:0x5740$/i, STLINK = /^0x0483:0x37[45]/i;
type Runner = (exe: string, args: string[], log: Log, cwd?: string) => Promise<void>;
export interface Stm32 { port: string; /** "0x0483:0x5740" of the port, when known. */ usb: string; base: number; known: number; dfu?: string; probe?: (what: 'read' | 'write', file: string, log: Log, cwd: string) => Promise<void>; run: Runner; find?: typeof findRom }
/** Tries the ways into the chip in turn: USB loader, serial loader, debug probe. */
export async function stm32(o: Stm32, what: 'read' | 'write', file: string, log: Log, cwd: string, fs: typeof import('node:fs')): Promise<void> {
  if (what === 'write' && !isProgram(fs.readFileSync(file), o.base)) throw new Error('STM32_NOT_PROGRAM');
  let list = ''; if (o.dfu) await o.run(o.dfu, ['-l'], (t) => { list += t; }, cwd).catch(() => {});
  const m = dfuFlash(list);
  if (m) {
    const get = (f: string) => o.run(o.dfu!, ['-d', '0483:df11', '-a', String(m.alt), '-s', `0x${m.base.toString(16)}:${m.size}`, '-U', f], log, cwd);
    if (what === 'read') return get(file);
    const d = fs.readFileSync(file); if (d.length > m.size) throw new Error('STM32_SMALLER');
    await o.run(o.dfu!, ['-d', '0483:df11', '-a', String(m.alt), '-s', `0x${m.base.toString(16)}`, '-D', file], log, cwd);
    await get(file + '.check'); if (!fs.readFileSync(file + '.check').subarray(0, d.length).equals(d)) throw new Error('STM32_VERIFY');
    return;
  }
  // The port made by the program on the chip itself cannot lead to the loader, nor can the one of an ST-Link.
  const x = o.port && !OWN_USB.test(o.usb) && !STLINK.test(o.usb) ? await (o.find ?? findRom)(o.port) : undefined;
  if (x) {
    try {
      log(`STM32 0x${x.rom.id.toString(16)}\n`, false); const d = what === 'write' ? fs.readFileSync(file) : undefined, step = progress(log, d?.length ?? o.known);
      if (d) await x.rom.writeAll(o.base, d, step); else fs.writeFileSync(file, await x.rom.readAll(o.base, o.known, step));
    } finally { await x.link.close(); }
    return;
  }
  if (!o.probe) throw new Error('STM32_HOW');
  try { await o.probe(what, file, log, cwd); } catch (e) { throw /PROBE_(MISSING|TOOL)/.test((e as Error).message) ? new Error('STM32_HOW') : e; }
}
