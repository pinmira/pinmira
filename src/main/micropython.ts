// MicroPython on a real board: run, write, files, and putting MicroPython itself on the board.
import { execFile } from 'node:child_process';
import crypto from 'node:crypto';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import path from 'node:path';
import type { Firmware } from '../shared/api';
import { crc32, forBoard, Repl, traceback, type BoardFile, type PyProblem } from '../shared/python';
import { drives, touch, uf2Drive } from './boardfiles';
import type { SerialService } from './serial';

type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;
type Log = (text: string, error: boolean) => void;
const pause = (ms: number) => new Promise<void>((ok) => setTimeout(ok, ms));
/** Chips that turn USB into a serial line. Their DTR and RTS lines are often wired to reset and start mode, so they stay off. */
const BRIDGES = /^(0x)?(1a86|10c4|0403|067b|1a40|4348)$/i;
const LIMIT = 8 << 20;

/** Files of a project that belong on the board, with "/" between folders. */
export function projectFiles(dir: string): { path: string; data: Buffer }[] {
  const list: { path: string; data: Buffer }[] = []; let total = 0;
  const walk = (d: string, rel: string) => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = rel + e.name; if (!forBoard(p)) continue; if (e.isDirectory()) walk(path.join(d, e.name), p + '/'); else if (e.isFile()) { const f = path.join(d, e.name); if ((total += fs.statSync(f).size) > LIMIT) throw new Error('PYTHON_TOO_BIG'); list.push({ path: p, data: fs.readFileSync(f) }); } } };
  walk(dir, ''); return list;
}

/** Emits "running" (true or false) and "done" (the error a program ended with, or nothing). */
export class PyBoard extends EventEmitter {
  private repl?: Repl;
  private running = false;
  constructor(private serial: SerialService, private vid: (port: string) => string | undefined) { super(); }

  private async open(port: string) {
    if (!port) throw new Error('PYTHON_PORT');
    const now = this.serial.current; if (now?.path === port && now.baudRate === 115200) return; // MicroPython talks at this speed; the monitor may have been opened with another.
    const native = !BRIDGES.test(this.vid(port) ?? '');
    await this.serial.open({ path: port, baudRate: 115200, dataBits: 8, parity: 'none', stopBits: 1, dtr: native, rts: native });
    if (!native) await pause(300); // Some of these boards start again when the port is opened.
  }
  /** One talk at a time; meanwhile the monitor does not see what goes over the line. */
  private async talk<T>(port: string, f: (r: Repl) => Promise<T>): Promise<T> {
    if (this.running) { await this.stop(); for (let i = 0; i < 60 && this.repl; i++) await pause(50); }
    if (this.repl) throw new Error('PYTHON_BUSY');
    await this.open(port);
    const r = this.repl = new Repl({ write: (d) => this.serial.write(d), pause, now: () => Date.now() }), closed = (s: { open: boolean }) => { if (!s.open) r.fail('PORT_CLOSED'); };
    this.serial.tap = (d) => r.feed(d); this.serial.on('state', closed);
    try { await r.enter(); return await f(r); } finally { this.serial.off('state', closed); this.serial.tap = undefined; this.repl = undefined; }
  }
  /** Runs a program without storing it. Comes back when it has started; "done" tells the rest. */
  async run(port: string, name: string, code: string, keep = false): Promise<void> {
    await new Promise<void>((started, fail) => {
      this.talk(port, async (r) => {
        if (!keep) await r.fresh(); // Without the variables and modules of the last run, as after switching on.
        this.running = true; this.emit('running', true);
        const e = await r.exec(code, { ms: 0, out: (d) => this.serial.show(d), started });
        await r.leave(); await pause(60);
        const p = e.error.trim() ? traceback(e.error, (f) => f === '<stdin>') : undefined; if (p?.file === '<stdin>') p.file = name;
        if (e.error.trim()) this.serial.show(new TextEncoder().encode(e.error.replaceAll('"<stdin>"', `"${name}"`)));
        this.emit('done', p);
      }).catch((e: Error) => { fail(e); if (this.running) this.emit('done', { file: '', line: 0, message: e.message } satisfies PyProblem); }).finally(() => { if (this.running) { this.running = false; this.emit('running', false); } });
    });
  }
  /** With a closed port there is nothing left to stop. */
  async stop() { await this.serial.write(Uint8Array.of(3, 3)).catch((e: Error) => { if (e.message !== 'PORT_CLOSED') throw e; }); }
  async clock(port: string): Promise<string> { return this.talk(port, async (r) => { const s = await r.clock(new Date()); await r.leave(); return s; }); }
  /** Starts boot.py and main.py on the board. */
  async restart(port: string) { await this.talk(port, async (r) => { await r.leave(); await pause(60); }); await this.serial.write(Uint8Array.of(4)); }
  /** Writes what is new or changed and starts the program. */
  async upload(port: string, dir: string, step: (percent: number, text: string) => void): Promise<{ sent: string[]; same: number }> {
    const files = projectFiles(dir), sent: string[] = [];
    await this.talk(port, async (r) => {
      const there = await r.list(), have = new Map(there.files.map((f) => [f.path, f])), change = files.filter((f) => { const h = have.get(f.path); return !h || h.size !== f.data.length || h.sum < 0 || h.sum !== crc32(f.data); });
      const need = change.reduce((n, f) => n + f.data.length, 0); if (there.space && need > there.free + change.reduce((n, f) => n + (have.get(f.path)?.size ?? 0), 0)) throw new Error('PYTHON_FULL');
      let done = 0; for (const f of change) { step(need ? (done / need) * 100 : 0, f.path); await r.put(f.path, f.data); done += f.data.length; sent.push(f.path); }
      await r.leave(); await pause(60);
    });
    await this.serial.write(Uint8Array.of(4));
    return { sent, same: files.length - sent.length };
  }
  files(port: string): Promise<{ files: BoardFile[]; free: number; space: number; machine: string; release: string }> { return this.talk(port, async (r) => { const a = await r.about(), l = await r.list(); await r.leave(); await pause(40); return { ...l, ...a }; }); }
  get(port: string, file: string): Promise<Uint8Array> { return this.talk(port, async (r) => { const d = await r.get(file); await r.leave(); await pause(40); return d; }); }
  remove(port: string, file: string): Promise<void> { return this.talk(port, async (r) => { await r.remove(file); await r.leave(); await pause(40); }); }
  /** Sends a board that runs MicroPython into its UF2 mode. */
  async bootloader(port: string) { await this.talk(port, async (r) => { await r.exec('import machine\nmachine.bootloader()', { ms: 1500 }).catch(() => {}); }).catch(() => {}); await this.serial.close(); }
}

// ---- MicroPython itself -----------------------------------------------------
const TOOL = '5.7.0', TOOLS: Record<string, [string, string]> = {
  'win32-x64': ['windows-amd64.zip', 'c97911246149141eab535b3a6dd5367cd3c16ba17098bce27ac6af780708c9e9'], 'linux-x64': ['linux-amd64.tar.gz', 'f35ac7ab299b1fcdcf2a583ef447705dcc2409c48ecf34178bb30587253b042b'],
  'linux-arm64': ['linux-aarch64.tar.gz', 'fdfca2b662987d76c0c22acee8ef0f07cb57e2e3a54d374cf17409bc14778e07'], 'darwin-x64': ['macos-amd64.tar.gz', 'a4774eb68d458e8159e3035fd0c4a18542b7fca5bd06482cf258b33f587a77a9'], 'darwin-arm64': ['macos-arm64.tar.gz', '91ed98320f1f591ba9c2895bf3b85bdda1a64542447fc314547dbd67cd43623c'],
};
/** Main version of an esptool, 0 when it does not run. All versions know the command "version"; "--version" is refused by some. */
export const esptoolMajor = (exe: string) => new Promise<number>((ok) => { execFile(exe, ['version'], { windowsHide: true, timeout: 60000 }, (_e, out) => ok(Number(/^esptool(?:\.py)? v(\d+)\./m.exec(String(out))?.[1] ?? 0))); });
/** Chips every esptool 4 knows; the newer ones need version 5. */
const OLD_CHIPS = /^esp(8266|32|32s2|32s3|32c3)$/;
/** The loader for chips of Espressif: from an installed ESP32 package, or loaded once from its maker. Version 5 comes first. */
async function esptool(packages: string, dir: string, chip: string, get: Get, major: (exe: string) => Promise<number>): Promise<{ exe: string; major: number }> {
  const name = process.platform === 'win32' ? 'esptool.exe' : 'esptool', find = (d: string): string[] => { try { return fs.readdirSync(d, { withFileTypes: true, recursive: true }).filter((e) => e.isFile() && e.name === name).map((e) => path.join(e.parentPath, e.name)); } catch { return []; /* Not there. */ } };
  const to = path.join(dir, `esptool-${TOOL}`), own = path.join(packages, 'esp32', 'tools', 'esptool_py'); let old: string | undefined;
  for (const exe of [...find(own).sort((a, b) => b.localeCompare(a, 'en', { numeric: true })), ...find(to)]) { const v = await major(exe); if (v >= 5) return { exe, major: v }; if (v === 4) old ??= exe; }
  if (old && OLD_CHIPS.test(chip)) return { exe: old, major: 4 };
  const f = TOOLS[`${process.platform}-${process.arch}`]; if (!f) throw new Error('PYTHON_ESPTOOL');
  const r = await get(`https://github.com/espressif/esptool/releases/download/v${TOOL}/esptool-v${TOOL}-${f[0]}`, { signal: AbortSignal.timeout(600000) }).catch(() => undefined); if (!r?.ok) throw new Error('PYTHON_ESPTOOL');
  const data = Buffer.from(await r.arrayBuffer()); if (crypto.createHash('sha256').update(data).digest('hex') !== f[1]) throw new Error('PYTHON_ESPTOOL');
  const tmp = to + '.part', pack = path.join(tmp, 'pack'), tar = process.platform === 'win32' ? path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32', 'tar.exe') : 'tar';
  fs.rmSync(tmp, { recursive: true, force: true }); fs.mkdirSync(tmp, { recursive: true }); fs.writeFileSync(pack, data);
  await new Promise<void>((ok, fail) => execFile(tar, ['-xf', pack, '-C', tmp], { windowsHide: true }, (e) => (e ? fail(new Error('PYTHON_ESPTOOL')) : ok())));
  fs.rmSync(pack); fs.rmSync(to, { recursive: true, force: true }); fs.renameSync(tmp, to);
  const exe = find(to)[0]; if (!exe) throw new Error('PYTHON_ESPTOOL'); if (process.platform !== 'win32') fs.chmodSync(exe, 0o755); return { exe, major: Number(TOOL.split('.')[0]) };
}

/** The published file of a board, kept for the next time. Refuses anything that is no program of the right kind. */
export async function firmwareFile(b: Firmware, dir: string, get: Get): Promise<string> {
  if (!b.file || !/^\/resources\/firmware\/[A-Za-z0-9_.-]+$/.test(b.file)) throw new Error('PYTHON_NO_FILE');
  const f = path.join(dir, path.basename(b.file)), good = (d: Buffer) => d.length > 100000 && (b.how === 'uf2' ? d.length % 512 === 0 && d.readUInt32LE(0) === 0x0a324655 && d.readUInt32LE(d.length - 512) === 0x0a324655 : d[0] === 0xe9);
  if (fs.existsSync(f) && good(fs.readFileSync(f))) return f;
  const r = await get('https://micropython.org' + b.file, { signal: AbortSignal.timeout(300000) }).catch(() => undefined); if (!r?.ok) throw new Error('PYTHON_DOWNLOAD');
  const d = Buffer.from(await r.arrayBuffer()); if (!good(d)) throw new Error('PYTHON_DOWNLOAD');
  fs.mkdirSync(dir, { recursive: true }); fs.writeFileSync(f, d); return f;
}
/** Which chip a UF2 drive belongs to, from its Board-ID; empty when it does not say. */
const chipOf = (id: string) => (/RP2350/i.test(id) ? 'rp2350' : /RPI-RP2|RP2040/i.test(id) ? 'rp2040' : /SAMD51|SAME5/i.test(id) ? 'samd51' : /SAMD21/i.test(id) ? 'samd21' : /nrf52/i.test(id) ? 'nrf52' : '');

export async function install(b: Firmware, o: { port: string; packages: string; tools: string; get: Get; board: PyBoard; serial: SerialService; run: (exe: string, args: string[], log: Log) => Promise<void>; log: Log; all?: () => string[]; wait?: number; major?: (exe: string) => Promise<number> }): Promise<void> {
  if (b.how === 'esp' && !o.port) throw new Error('PYTHON_PORT');
  const file = await firmwareFile(b, path.join(o.tools, 'micropython'), o.get);
  if (b.how === 'esp') {
    const { exe, major } = await esptool(o.packages, o.tools, b.mcu, o.get, o.major ?? esptoolMajor); if (o.serial.current?.path === o.port) await o.serial.close();
    // The old content is erased: a file system of another program would be in the way.
    const chip = ['--chip', b.mcu, '--port', o.port, '--baud', '460800'], at = '0x' + (b.at ?? 0).toString(16);
    if (major >= 5) { await o.run(exe, [...chip, 'write-flash', '--erase-all', at, file], o.log); return; }
    // Version 4 spells its commands differently. Between the two steps the chip stays in its loader, so a USB port of its own does not go away.
    await o.run(exe, [...chip, '--after', 'no_reset', 'erase_flash'], o.log); await o.run(exe, [...chip, 'write_flash', at, file], o.log); return;
  }
  const all = o.all ?? drives, find = () => uf2Drive(all()); let d = find();
  if (!d && o.port) {
    // A board with an Arduino program listens for 1200 baud, one with MicroPython can be asked.
    if (o.serial.current?.path === o.port) await o.serial.close();
    await touch(o.port, false).catch(() => ''); for (let i = 0; i < 12 && !(d = find()); i++) await pause(250);
    if (!d) { await o.board.bootloader(o.port); for (let i = 0; i < 24 && !(d = find()); i++) await pause(250); }
  }
  for (let i = 0; !d && i < (o.wait ?? 0) * 4; i++) { await pause(250); d = find(); }
  if (!d) throw new Error('PYTHON_BOOTSEL');
  const chip = chipOf(d.board); if (chip && b.mcu && chip !== b.mcu) throw new Error('PYTHON_WRONG_CHIP');
  // The drive goes away as soon as the last block has arrived, so the end of the copy may look like an error.
  try { fs.copyFileSync(file, path.join(d.dir, path.basename(file))); } catch (e) { await pause(1500); if (find()) throw e; }
  for (let i = 0; i < 40 && find(); i++) await pause(250);
  if (find()) throw new Error('PYTHON_COPY');
}
