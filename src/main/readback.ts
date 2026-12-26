// Reads the program out of a connected board, says what is in it and can write it back.
// A chip holds machine code only: names and comments are gone. The source comes back in two cases,
// when this app uploaded the program (a copy is kept), or when it was put on the board with it.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import type { BoardReading } from '../shared/api';
import type { DebugConfig } from './debug';
import { run } from './fsimage';
import { route, type Way } from '../shared/chips';
import { circuitPython, microPython, uf2Drive } from './boardfiles';
import { probe } from './probe';
import { openLink, stm32, type Link } from './stm32';
import { nmPath } from './symbols';

type Props = Record<string, string>;
export type Log = (t: string, e: boolean) => void;
export type Step = { exe: string; args: string[] } | { go: (log: Log, cwd: string) => Promise<void> };
export async function runSteps(steps: Step[], log: Log, cwd: string) { for (const s of steps) await ('go' in s ? s.go(log, cwd) : run(s.exe, s.args, log, cwd)); }
export interface ReadPlan {
  family: Way; ext: 'hex' | 'bin' | 'uf2'; read(file: string): Step[]; write(file: string): Step[];
  /** Where the program starts inside the read data. */ start: number;
  /** The whole chip is read and written, with its bootloader. */ whole?: boolean;
}
export interface PlanOptions { port: string; /** "0x0483:0x5740" of the port. */ usb?: string; debug?: DebugConfig; /** Properties of the chosen programmer. */ programmer?: Props; openocd?: () => Promise<{ exe: string; dir: string }>; drives?: string[] }

const exe = (p?: string) => (p ? [p, p + '.exe'].find((f) => fs.existsSync(f) && fs.statSync(f).isFile()) : undefined);
/** Fills in {other.property}, as the engine does. */
export const expand = (p: Props, s = '', depth = 0): string => (depth > 9 ? s : s.replace(/\{([\w.-]+)\}/g, (_m, k: string) => (p[k] === undefined ? '' : expand(p, p[k], depth + 1))));
const size = (s?: string) => { const m = /^(\d+)\s*([KM])B?$/i.exec(s ?? ''); return m ? Number(m[1]) * (m[2].toUpperCase() === 'M' ? 1 << 20 : 1024) : 0; };
const nr = (s?: string) => Number(s) || 0;

/** The board must be sent into its bootloader first (chips with USB of their own). */
export const needsTouch = (p: Props, port: string) => !!port && expand(p, p['upload.use_1200bps_touch']) === 'true' && ['avrdude', 'bossac', 'esptool'].includes(route(p).ways[0]);
/** One programmer out of the programmers.txt files of the packages. */
export function programmerProps(files: string[], id: string): Props | undefined {
  const out: Props = {}, key = id.split(':').at(-1)! + '.';
  for (const f of files) { let t = ''; try { t = fs.readFileSync(f, 'utf8'); } catch { continue; } for (const l of t.split(/\r?\n/)) if (l.startsWith(key)) { const i = l.indexOf('='); if (i > 0) out[l.slice(key.length, i).trim()] = l.slice(i + 1).trim(); } if (Object.keys(out).length) return out; }
  return undefined;
}

export function readPlan(p: Props, o: PlanOptions): ReadPlan {
  const get = (k: string) => expand(p, p[k]), mcu = get('build.mcu'), speed = get('upload.speed') || '115200', { port } = o, r = route(p), known = nr(get('upload.maximum_size'));
  const needPort = () => { if (!port) throw new Error('READ_NO_PORT'); }, way = r.ways[0], drive = r.ways.includes('uf2') ? uf2Drive(o.drives) : undefined;
  if (way === 'none') throw new Error(r.why === 'closed' ? 'READ_CLOSED' : 'READ_UNSUPPORTED');
  if (r.core === 'avr') {
    const dir = expand(p, p['tools.avrdude.path'] || p['runtime.tools.avrdude.path']), e = exe(path.join(dir, 'bin', 'avrdude')) ?? exe(path.join(dir, 'avrdude')), isp = o.programmer;
    if (!e) throw new Error('READ_TOOL');
    if (!isp && way !== 'avrdude') throw new Error('READ_ISP');
    const conf = [path.join(dir, 'etc', 'avrdude.conf'), path.join(dir, 'avrdude.conf'), path.join(p['runtime.platform.path'] ?? '', 'avrdude.conf')].find((f) => fs.existsSync(f)), base = [...(conf ? ['-C', conf] : []), '-p', mcu];
    // avrdude splits its -U option at ":", so the file is named without a drive.
    const u = (what: string, f: string) => ['-U', `flash:${what}:${path.basename(f)}:i`];
    if (isp) {
      const all: Props = { ...p, ...Object.fromEntries(Object.entries(isp).flatMap(([k, v]) => [[k, v], ['program.' + k.replace(/^program\./, ''), v]])), 'serial.port': port, 'serial.port.file': path.basename(port) }, extra = expand(all, isp['program.extra_params'] ?? '');
      if (/\{serial\.port/.test(isp['program.extra_params'] ?? '')) needPort();
      const link = [...base, '-c', expand(all, isp['program.protocol'] || isp.protocol), ...(extra.match(/(?:"[^"]*"|\S)+/g) ?? []).map((x) => x.replace(/"/g, ''))];
      return { family: 'isp', ext: 'hex', start: 0, whole: true, read: (f) => [{ exe: e, args: [...link, ...u('r', f)] }], write: (f) => [{ exe: e, args: [...link, ...u('w', f)] }] };
    }
    needPort(); const line = [...base, '-c', get('upload.protocol') || 'arduino', '-P', port, '-b', speed];
    return { family: 'avrdude', ext: 'hex', start: 0, read: (f) => [{ exe: e, args: [...line, ...u('r', f)] }], write: (f) => [{ exe: e, args: [...line, '-D', ...u('w', f)] }] };
  }
  if (way === 'esptool') {
    needPort();
    const chip = (/^esp\w+/i.test(mcu) ? mcu : get('build.chip') || 'auto').toLowerCase(), modern = Object.entries(p).some(([k, v]) => k.startsWith('tools.esptool_py.') && v.includes('write-flash'));
    const native = exe(path.join(expand(p, p['tools.esptool_py.path'] || p['runtime.tools.esptool_py.path']), 'esptool')), python = exe(expand(p, p['runtime.tools.python3.path']) + '/python3'), script = path.join(p['runtime.platform.path'] ?? '', 'tools', 'esptool', 'esptool.py');
    const head = native ? { exe: native, args: [] as string[] } : python && fs.existsSync(script) ? { exe: python, args: ['-I', script] } : undefined;
    if (!head) throw new Error('READ_TOOL');
    // The new tool finds the size of the flash itself; the setting of the project may name a smaller one.
    const base = [...head.args, '--chip', chip, '--port', port, '--baud', speed], bytes = modern ? 'ALL' : '0x' + (size(p['build.flash_size']) || 4 << 20).toString(16);
    return { family: 'esptool', ext: 'bin', start: chip === 'esp8266' ? 0 : 0x10000, read: (f) => [{ exe: head.exe, args: [...base, modern ? 'read-flash' : 'read_flash', '0', bytes, f] }], write: (f) => [{ exe: head.exe, args: [...base, modern ? 'write-flash' : 'write_flash', '0', f] }] };
  }
  const own = o.debug && exe(o.debug.serverPath);
  /** The files of the package first, when it has some: they know its probe. */
  const swd = async (what: 'read' | 'write', f: string, log: Log, cwd: string) => {
    const wch = way === 'wch', scripts = own && o.debug!.scripts.length ? o.debug!.scripts : undefined; if (wch && !own) throw new Error('READ_TOOL');
    const tool = own && scripts ? { exe: own, dir: o.debug!.scriptsDir } : await o.openocd?.(); if (!tool) throw new Error('PROBE_TOOL');
    const x = { exe: tool.exe, dir: tool.dir || undefined, route: r, known: known + nr(get('upload.offset')) % 0x1000000, run };
    try { await probe({ ...x, scripts }, what, f, log, cwd); } catch (e) { if (wch || !scripts || !o.openocd || (e as Error).message !== 'PROBE_MISSING') throw e; await probe({ ...x, ...(await o.openocd()) }, what, f, log, cwd); }
  };
  if (way === 'picotool') {
    const e = exe(path.join(expand(p, p['runtime.tools.pqt-picotool.path'] || p['runtime.tools.rp2040tools.path'] || p['tools.picotool.path']), 'picotool'));
    if (!e) throw new Error('READ_TOOL');
    return { family: 'picotool', ext: 'uf2', start: 0, read: (f) => [{ exe: e, args: ['save', '-a', f, '-f'] }], write: (f) => [{ exe: e, args: ['load', f, '-f', '-x'] }] };
  }
  if (way === 'mspdebug') {
    const e = exe(path.join(expand(p, p['runtime.tools.mspdebug.path'] || p['tools.mspdebug.path']), 'mspdebug')) ?? exe(path.join(expand(p, p['runtime.tools.mspdebug.path']), 'bin', 'mspdebug')); if (!e) throw new Error('READ_TOOL');
    // Small chips have their flash at the top of the first 64 KB, bigger ones from 0x4400 on.
    const said = get('upload.protocol'), driver = ['rf2500', 'uif', 'ezfet', 'olimex'].includes(said) ? said : 'tilib', at = known && known <= 0xbc00 ? 0x10000 - known : 0x4400, n = known || 0xbc00;
    const take = async (f: string, log: Log, cwd: string) => { let out = ''; await run(e, ['-q', driver, `hexout 0x${at.toString(16)} 0x${n.toString(16)} ${path.basename(f)}`], (t, x) => { out += t; log(t, x); }, cwd).catch((e: Error) => { throw /No unused FET/i.test(out) ? new Error('READ_LAUNCHPAD') : e; }); if (!fs.existsSync(f)) throw new Error('READ_EMPTY'); };
    return { family: 'mspdebug', ext: 'hex', start: at, read: (f) => [{ go: (log, cwd) => take(f, log, cwd) }], write: (f) => [{ go: async (log, cwd) => {
      // What was written is read again.
      await run(e, ['-q', driver, `prog ${path.basename(f)}`], log, cwd); const check = path.join(cwd, 'check.hex'); await take(check, log, cwd);
      const want = toBin(f), have = toBin(check); if (have.length < used(want) || !want.subarray(at, used(want)).equals(have.subarray(at, used(want)))) throw new Error('STM32_VERIFY');
    } }] };
  }
  if (way === 'pic32') {
    const e = exe(path.join(expand(p, p['tools.pic32prog.path'] || p['runtime.tools.pic32prog.path']), 'pic32prog')); if (!e) throw new Error('READ_TOOL');
    // The size of the flash is a part of the chip's name: 32MX795F512L, 32MZ2048EFG100.
    const m = /32mx\d{3}f(\d+)|32mz(\d{4})/i.exec(mcu), bytes = (Number(m?.[1] ?? m?.[2]) || Math.ceil(known / 1024)) * 1024, hid = /hid/.test(p['upload.tool'] ?? '') && p['usb.vid'];
    if (!hid) needPort(); if (!bytes) throw new Error('READ_UNSUPPORTED');
    return { family: 'pic32', ext: 'bin', start: 0, read: (f) => [{ exe: e, args: ['-d', hid ? `${get('usb.protocol') || 'hid'}:${get('usb.vid')}:${get('usb.pid')}` : port, ...(hid ? [] : ['-b', speed]), '-r', f, '0x9d000000', String(bytes)] }], write: () => { throw new Error('PROBE_NO_WRITE'); } };
  }
  if (drive?.current) return { family: 'uf2', ext: 'uf2', start: 0, read: (f) => [{ go: async (log) => { log(`${drive.board} ${drive.dir}\n`, false); await fs.promises.copyFile(drive.current!, f); } }], write: (f) => [{ go: async () => {
    // The board restarts as soon as it has everything, sometimes before the copy is reported as done.
    await fs.promises.copyFile(f, path.join(drive.dir, 'program.uf2')).catch((e) => { if (fs.existsSync(path.join(drive.dir, 'INFO_UF2.TXT'))) throw e; });
  } }] };
  if (way === 'bossac' && port) {
    const e = exe(path.join(expand(p, p['tools.bossac.path'] || p['runtime.tools.bossac.path']), 'bossac'));
    if (!e) throw new Error('READ_TOOL');
    const base = [`--port=${path.basename(port)}`, '-U', ...(p['upload.native_usb'] ? [get('upload.native_usb')] : [])], sam3 = r.base === 0x80000, at = sam3 ? [] : [`--offset=${get('upload.offset') || '0x2000'}`];
    return { family: 'bossac', ext: 'bin', start: 0, read: (f) => [{ exe: e, args: [...base, ...at, `-r0x${(known || 0x3e000).toString(16)}`, f, '-R'] }], write: (f) => [{ exe: e, args: [...base, ...at, '-e', '-w', '-v', f, '-R'] }] };
  }
  if (way === 'stm32') {
    const s = { port, usb: o.usb ?? '', base: r.base, known, dfu: exe(path.join(expand(p, p['runtime.tools.STM32Tools.path']), process.platform === 'win32' ? 'win' : process.platform === 'darwin' ? 'macosx' : 'linux', 'dfu-util')) ?? exe(path.join(expand(p, p['runtime.tools.dfu-util.path']), 'dfu-util')), probe: swd, run };
    return { family: 'stm32', ext: 'bin', start: 0, whole: true, read: (f) => [{ go: (log, cwd) => stm32(s, 'read', f, log, cwd, fs) }], write: (f) => [{ go: (log, cwd) => stm32(s, 'write', f, log, cwd, fs) }] };
  }
  const go = (what: 'read' | 'write') => (f: string): Step[] => [{ go: (log, cwd) => swd(what, f, log, cwd).catch((e: Error) => { throw e.message === 'PROBE_MISSING' && r.ways.includes('uf2') ? new Error('READ_DRIVE') : e; }) }];
  return { family: way === 'wch' ? 'wch' : 'probe', ext: 'bin', start: nr(get('upload.offset')) % 0x1000000, whole: true, read: go('read'), write: go('write') };
}

// ---- file formats ----------------------------------------------------------
export function hexToBin(text: string): Buffer {
  const parts: [number, Buffer][] = []; let base = 0, end = 0;
  for (const l of text.split(/\r?\n/)) {
    if (l[0] !== ':') continue;
    const b = Buffer.from(l.slice(1), 'hex'), n = b[0], a = b.readUInt16BE(1), d = b.subarray(4, 4 + n);
    if (b.reduce((x, y) => x + y, 0) & 255) throw new Error('READ_DAMAGED');
    if (b[3] === 0) { parts.push([base + a, d]); end = Math.max(end, base + a + n); } else if (b[3] === 2) base = d.readUInt16BE(0) << 4; else if (b[3] === 4) base = d.readUInt16BE(0) * 65536;
  }
  const out = Buffer.alloc(Math.min(end, 64 << 20), 255);
  for (const [a, d] of parts) d.copy(out, a);
  return out;
}
export function binToHex(d: Buffer): string {
  const line = (type: number, a: number, x: Buffer) => { const b = Buffer.concat([Buffer.from([x.length, a >> 8, a & 255, type]), x]); return ':' + b.toString('hex').toUpperCase() + ((-b.reduce((p, q) => p + q, 0)) & 255).toString(16).padStart(2, '0').toUpperCase(); }, out: string[] = [];
  for (let i = 0; i < d.length; i += 16) { if (i && i % 65536 === 0) out.push(line(4, 0, Buffer.from([i >> 24, (i >> 16) & 255]))); const x = d.subarray(i, i + 16); if (x.some((y) => y !== 255)) out.push(line(0, i & 65535, x)); }
  return [...out, ':00000001FF', ''].join('\n');
}
const FLASH = 0x10000000;
/** 0x10ffff00 is a marker for a fault of the RP2350, not program. */
export function uf2ToBin(d: Buffer): Buffer {
  let end = 0; const parts: [number, Buffer][] = [];
  for (let i = 0; i + 512 <= d.length; i += 512) { if (d.readUInt32LE(i) !== 0x0a324655) throw new Error('READ_DAMAGED'); const to = d.readUInt32LE(i + 12), a = to >= FLASH ? to - FLASH : to, n = d.readUInt32LE(i + 16); if (a > 32 << 20 || n > 476 || to === 0x10ffff00) continue; parts.push([a, d.subarray(i + 32, i + 32 + n)]); end = Math.max(end, a + n); }
  const out = Buffer.alloc(end, 255); for (const [a, x] of parts) x.copy(out, a); return out;
}
export const toBin = (file: string) => { const d = fs.readFileSync(file); return file.endsWith('.hex') ? hexToBin(d.toString('latin1')) : file.endsWith('.uf2') ? uf2ToBin(d) : d; };
/** Length of the program without the empty (0xFF) rest. */
export const lead = (d: Buffer) => { let n = 0; while (n < d.length && d[n] === 255) n++; return n; };
export const used = (d: Buffer) => { let n = d.length; while (n && d[n - 1] === 255) n--; return n; };

// ---- source kept with an upload --------------------------------------------
export interface Source { name: string; fqbn: string; time: number; files: Record<string, string> }
const MARK = Buffer.from('PINMIRA1'), OLD_MARK = Buffer.from('KARTSRC1') /* On boards written before the first release. */, sha = (d: Buffer) => crypto.createHash('sha256').update(d).digest('hex');
/** The text files of a project; nothing big and nothing that is no source. */
export function collect(sketch: string, fqbn: string): Source {
  const files: Record<string, string> = {}; let total = 0;
  for (const f of (fs.readdirSync(sketch, { recursive: true, encoding: 'utf8' })).sort()) {
    if (/(^|[\\/])(\.git|build|node_modules)([\\/]|$)/.test(f) || !/\.(ino|pde|c|cc|cpp|h|hpp|s|ya?ml|md|txt)$/i.test(f)) continue;
    const full = path.join(sketch, f), s = fs.statSync(full); if (!s.isFile() || s.size > 512 * 1024 || (total += s.size) > 2 << 20) continue;
    files[f.replace(/\\/g, '/')] = fs.readFileSync(full, 'utf8');
  }
  return { name: path.basename(sketch), fqbn, time: Date.now(), files };
}
/** Files made by a build that hold the program as it lies in the chip. */
const image = (dir: string) => { const l = fs.readdirSync(dir), pick = l.find((f) => f.endsWith('.ino.hex')) ?? l.find((f) => f.endsWith('.ino.uf2')) ?? l.find((f) => /\.ino\.bin$/.test(f)); return pick && path.join(dir, pick); };
export function remember(store: string, buildPath: string, src: Source) {
  const f = image(buildPath); if (!f) return;
  const whole = toBin(f), from = lead(whole) & ~255, d = whole.subarray(from), n = used(d); if (!n) return;
  fs.mkdirSync(store, { recursive: true });
  fs.writeFileSync(path.join(store, `${n}-${sha(d.subarray(0, n))}${from ? '-' + from : ''}.json.gz`), zlib.gzipSync(JSON.stringify(src)));
  const all = fs.readdirSync(store).map((x) => ({ x, t: fs.statSync(path.join(store, x)).mtimeMs })).sort((a, b) => b.t - a.t);
  for (const { x } of all.slice(300)) fs.rmSync(path.join(store, x));
}
export function recall(store: string, d: Buffer, start: number): Source | undefined {
  if (!fs.existsSync(store)) return undefined;
  for (const f of fs.readdirSync(store)) {
    const m = /^(\d+)-([0-9a-f]{64})(?:-(\d+))?\.json\.gz$/.exec(f), n = Number(m?.[1]); if (!m) continue;
    for (const at of new Set([Number(m[3] ?? 0), start, 0])) if (at + n <= d.length && sha(d.subarray(at, at + n)) === m[2]) return JSON.parse(zlib.gunzipSync(fs.readFileSync(path.join(store, f))).toString('utf8'));
  }
  return undefined;
}
export const pack = (s: Source) => { const z = zlib.deflateRawSync(JSON.stringify(s), { level: 9 }), h = Buffer.alloc(8); h.writeUInt32LE(z.length, 0); h.writeUInt32LE(zlib.crc32(z), 4); return Buffer.concat([MARK, h, z]); };
export function unpack(d: Buffer): Source | undefined {
  for (const mark of [MARK, OLD_MARK]) for (let i = d.indexOf(mark); i >= 0; i = d.indexOf(mark, i + 1)) { if (i + 16 > d.length) break; const n = d.readUInt32LE(i + 8), z = d.subarray(i + 16, i + 16 + n); if (z.length === n && zlib.crc32(z) === d.readUInt32LE(i + 12)) try { return JSON.parse(zlib.inflateRawSync(z, { maxOutputLength: 32 << 20 }).toString('utf8')); } catch { /* Looks like it, but is not. */ } }
  return undefined;
}
/** Puts the source behind the program in the empty flash. The program itself stays exactly the same. */
export function attach(buildPath: string, src: Source, limit: number): 'ok' | 'full' | 'unsupported' {
  const f = image(buildPath); if (!f || f.endsWith('.bin')) return 'unsupported';
  const d = toBin(f), page = f.endsWith('.uf2') ? 4096 : 256, at = Math.ceil(used(d) / page) * page, s = pack(src);
  if (at + s.length > limit) return 'full';
  if (f.endsWith('.hex')) { const all = Buffer.alloc(at + s.length, 255); d.copy(all); s.copy(all, at); fs.writeFileSync(f, binToHex(all)); return 'ok'; }
  const old = fs.readFileSync(f), blocks = Math.ceil(s.length / 256), have = old.length / 512, out = Buffer.concat([old, ...Array.from({ length: blocks }, (_, i) => { const b = Buffer.alloc(512); old.copy(b, 0, 0, 32); b.writeUInt32LE(FLASH + at + i * 256, 12); b.writeUInt32LE(256, 16); s.copy(b, 32, i * 256, (i + 1) * 256); b.writeUInt32LE(0x0ab16f30, 508); return b; })]);
  for (let i = 0; i < have + blocks; i++) { out.writeUInt32LE(i, i * 512 + 20); out.writeUInt32LE(have + blocks, i * 512 + 24); }
  fs.writeFileSync(f, out);
  return 'ok';
}

// ---- what is in it ---------------------------------------------------------
/** Readable texts, in the order they lie in the chip. */
export function texts(d: Buffer, min = 6): string[] {
  const out: string[] = [], s = d.toString('latin1');
  for (const m of s.matchAll(/(?:[\x20-\x7e]|[\xc3-\xc5][\x80-\xbf]|[\r\n\t](?=[\x20-\x7e]))+/g)) { const t = Buffer.from(m[0], 'latin1').toString('utf8').trim(); if (t.length >= min && /\p{L}{3}/u.test(t) && new Set(t).size > 3 && (t.match(/[\p{L}\d ]/gu)?.length ?? 0) / t.length > 0.7) out.push(t); }
  return [...new Set(out)].slice(0, 2000);
}
/** Machine instructions as text, with the tools of the board package. */
export async function listing(p: Props, d: Buffer, family: ReadPlan['family'], work: string): Promise<string | undefined> {
  const nm = nmPath(p), dump = nm?.replace(/nm(\.exe)?$/, 'objdump$1');
  if (!dump || !fs.existsSync(dump) || family === 'esptool') return undefined; // ESP programs lie in pieces at several addresses.
  const f = path.join(work, 'program.bin'), avr = /avr/i.test(path.basename(dump)), base = avr ? 0 : (family === 'bossac' ? nr(p['upload.offset']) || (route(p).base ? 0 : 0x2000) : 0) + route(p).base, skip = lead(d) & ~255; // Empty flash in front is left out.
  fs.writeFileSync(f, d.subarray(skip));
  let out = '';
  await run(dump, ['-D', '-b', 'binary', ...(avr ? ['-m', d.length > 65536 ? 'avr6' : 'avr5'] : /arm/i.test(path.basename(dump)) ? ['-m', 'arm', '-M', 'force-thumb'] : /riscv/i.test(path.basename(dump)) ? ['-m', 'riscv:rv32'] : /msp430/i.test(path.basename(dump)) ? ['-m', 'msp430'] : []), `--adjust-vma=0x${(base + skip).toString(16)}`, f], (t, e) => { if (!e) out += t; });
  return out.replace(/^.*file format.*$/m, '').trimStart();
}

export async function readBoard(o: { props: Props; port: string; plan: () => Promise<ReadPlan>; store: string; to: string; board: string; log: Log; drives?: string[]; link?: (port: string) => Promise<Link> }): Promise<BoardReading> {
  const work = fs.mkdtempSync(path.join(path.dirname(o.store), 'read-')), py = path.join(o.to, 'python');
  // A board with CircuitPython holds the source itself, as files on its drive.
  let python = circuitPython(py, o.drives);
  const files = () => (python ? { dir: py, files: python } : undefined);
  try {
    const plan = await o.plan(), raw = path.join(work, 'program.' + plan.ext);
    await runSteps(plan.read(raw), o.log, work);
    if (!fs.existsSync(raw) || !fs.statSync(raw).size) throw new Error('READ_EMPTY');
    const d = toBin(raw), n = used(d), avr = plan.family === 'avrdude' || plan.family === 'isp';
    // A chip with read protection answers with nothing but zeros or ones.
    if (!n || d.every((x) => x === d[0])) throw new Error('READ_PROTECTED');
    const boot = Number(o.props['upload.maximum_size']) || d.length, program = avr ? used(d.subarray(0, boot)) : n;
    const source = unpack(d) ?? recall(o.store, d, plan.start), found = texts(d.subarray(0, program)), code = await listing(o.props, d.subarray(0, Math.min(program, 4 << 20)), plan.family, work).catch(() => undefined);
    // MicroPython gives its files over the serial line.
    if (!python && o.port && found.some((t) => /MicroPython/.test(t))) { const l = await waitFor(() => (o.link ?? ((p: string) => openLink(p, 115200, 'none')))(o.port)); if (l) try { python = await microPython(l, py); } catch (e) { o.log((e as Error).message + '\n', true); } finally { await l.close(); } }
    fs.mkdirSync(o.to, { recursive: true });
    const file = path.join(o.to, 'program.' + plan.ext); fs.copyFileSync(raw, file);
    fs.writeFileSync(path.join(o.to, 'texts.txt'), found.join('\n') + '\n'); if (code) fs.writeFileSync(path.join(o.to, 'instructions.s'), code);
    return { dir: o.to, file, size: program, total: d.length, hash: sha(d.subarray(0, n)), texts: found.slice(0, 200), listing: code ? path.join(o.to, 'instructions.s') : undefined, source: source && { name: source.name, time: source.time, files: Object.keys(source.files).length }, kind: source ? (unpack(d) ? 'attached' : 'remembered') : undefined, python: files() };
  } catch (e) {
    if (!python) throw e; // The files are what counts; the rest could not be read.
    return { dir: o.to, file: '', size: 0, total: 0, hash: '', texts: [], python: files() };
  } finally { fs.rmSync(work, { recursive: true, force: true }); }
}
/** The board needs a moment until its port is there again. */
async function waitFor<T>(f: () => Promise<T>): Promise<T | undefined> { for (let i = 0; i < 20; i++) { try { return await f(); } catch { await new Promise((ok) => setTimeout(ok, 250)); } } return undefined; }
export function saveSource(s: Source, to: string): string {
  const name = /^[A-Za-z0-9_][A-Za-z0-9_.-]{0,62}$/.test(s.name) ? s.name : 'Pinmira'; let dir = path.join(to, name); for (let i = 2; fs.existsSync(dir); i++) dir = path.join(to, `${name}_${i}`);
  for (const [f, t] of Object.entries(s.files)) {
    const file = path.resolve(dir, f), rel = path.relative(dir, file); if (rel.startsWith('..') || path.isAbsolute(rel)) continue; // A manipulated chip must not write elsewhere.
    fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, t);
  }
  const main = path.join(dir, s.name + '.ino'), now = path.join(dir, path.basename(dir) + '.ino'); if (main !== now && fs.existsSync(main)) fs.renameSync(main, now);
  return dir;
}
