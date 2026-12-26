// Ways to a board that need no tool: the jump into its bootloader, its UF2 drive, and the Python files on it.
import fs from 'node:fs';
import path from 'node:path';
import { SerialPort } from 'serialport';
import type { Link } from './stm32';

const pause = (ms: number) => new Promise<void>((ok) => setTimeout(ok, ms));
const names = async () => (await SerialPort.list()).map((p) => p.path);

/** Boards with USB in the chip itself wait for a short visit at 1200 baud and then start their bootloader, mostly at another port. */
export async function touch(port: string, other = true, list = names, open = visit): Promise<string> {
  const before = await list(); await open(port);
  let gone = false; if (!other) { await pause(500); return port; } // This board keeps its port.
  for (let i = 0; i < 40; i++) { // Up to ten seconds, as the IDE of Arduino does it.
    await pause(250);
    const now = await list(), fresh = now.find((p) => !before.includes(p)); if (fresh) { await pause(300); return fresh; }
    if (!now.includes(port)) gone = true; else if (gone || i > 12) { await pause(300); return port; }
  }
  return port;
}
async function visit(port: string) {
  const p = new SerialPort({ path: port, baudRate: 1200, autoOpen: false });
  await new Promise<void>((ok, fail) => p.open((e) => (e ? fail(e) : ok())));
  await new Promise<void>((ok) => p.set({ dtr: false }, () => ok())); await pause(100);
  await new Promise<void>((ok) => p.close(() => ok()));
}

/** Drives that may belong to a board. */
export function drives(): string[] {
  const list = (d: string) => { try { return fs.readdirSync(d).map((x) => path.join(d, x)); } catch { return []; } };
  if (process.platform === 'win32') return Array.from('DEFGHIJKLMNOPQRSTUVWXYZ', (c) => c + ':\\');
  return process.platform === 'darwin' ? list('/Volumes') : ['/media', '/run/media'].flatMap(list).flatMap((d) => [d, ...list(d)]);
}
export interface Uf2Drive { dir: string; board: string; /** The bootloader shows the flash as this file. */ current?: string }
export function uf2Drive(all = drives()): Uf2Drive | undefined {
  for (const dir of all) {
    const info = path.join(dir, 'INFO_UF2.TXT'); let text: string; try { text = fs.readFileSync(info, 'utf8'); } catch { continue; }
    const f = path.join(dir, 'CURRENT.UF2');
    return { dir, board: /Board-ID:\s*(.+)/i.exec(text)?.[1].trim() ?? '', current: fs.existsSync(f) ? f : undefined };
  }
  return undefined;
}

/** Copies a file tree from a board. It must not lead out of the target folder, and not fill the disk. */
function put(to: string, name: string, d: Buffer) {
  const f = path.resolve(to, name), rel = path.relative(to, f); if (!rel || rel.startsWith('..') || path.isAbsolute(rel)) return 0;
  fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, d); return 1;
}
const LIMIT = 32 << 20;
/** CircuitPython shows its files as a drive with boot_out.txt. */
export function circuitPython(to: string, all = drives()): number {
  const dir = all.find((d) => { try { return /CircuitPython/i.test(fs.readFileSync(path.join(d, 'boot_out.txt'), 'utf8')); } catch { return false; } });
  if (!dir) return 0;
  let n = 0, total = 0;
  for (const e of fs.readdirSync(dir, { recursive: true, encoding: 'utf8' })) {
    if (/(^|[\\/])(\.|System Volume Information)/.test(e)) continue;
    const f = path.join(dir, e), s = fs.lstatSync(f); if (!s.isFile() || (total += s.size) > LIMIT) continue;
    n += put(to, e, fs.readFileSync(f));
  }
  return n;
}

// The board prints every file as lines of hex, so no byte of a file can be taken for the end of the answer.
const SCRIPT = `
import os
try:
 from binascii import hexlify as h
except ImportError:
 from ubinascii import hexlify as h
def w(d):
 for n in sorted(os.listdir(d or '/')):
  p=d+'/'+n
  try:
   s=os.stat(p)
  except OSError:
   continue
  if s[0]&0x4000:
   w(p)
  else:
   print('F',s[6],h(p.encode()).decode())
   with open(p,'rb') as f:
    while 1:
     b=f.read(96)
     if not b: break
     print(h(b).decode())
w('')
print('END')
`;
/** Reads up to the given end mark. */
async function until(l: Link, mark: string, quiet: number, whole = 600000): Promise<string> {
  let s = ''; const end = Date.now() + whole; let last = Date.now();
  while (Date.now() < end && Date.now() - last < quiet) { const d = await l.read(1024, 60); if (d.length) { s += d.toString('latin1'); last = Date.now(); if (s.length > LIMIT * 3) break; } if (s.endsWith(mark)) return s; }
  throw new Error('PYTHON_SILENT');
}
/** Takes the files of a MicroPython board over its serial line (raw REPL), then lets its program start again. */
export async function microPython(l: Link, to: string): Promise<number> {
  const send = (s: string) => l.write(Buffer.from(s, 'latin1'));
  await send('\r\x03\x03'); await pause(200); l.clear(); await send('\r\x01');
  await until(l, 'raw REPL; CTRL-B to exit\r\n>', 1500);
  try {
    for (let i = 0; i < SCRIPT.length; i += 128) { await send(SCRIPT.slice(i, i + 128)); await pause(10); } // Small buffers on the board.
    await send('\x04');
    const s = await until(l, '\x04>', 8000), m = /^OK([^\x04]*)\x04([^\x04]*)\x04>$/.exec(s); if (!m || m[2].trim()) throw new Error('PYTHON_READ');
    const lines = m[1].split(/\r?\n/); if (!lines.includes('END')) throw new Error('PYTHON_READ');
    let n = 0;
    for (let i = 0; i < lines.length; i++) {
      const f = /^F (\d+) ([0-9a-f]*)$/.exec(lines[i]); if (!f) continue;
      const parts: string[] = []; while (/^[0-9a-f]+$/.test(lines[i + 1] ?? '')) parts.push(lines[++i]);
      const d = Buffer.from(parts.join(''), 'hex'); if (d.length !== Number(f[1])) throw new Error('PYTHON_READ');
      n += put(to, Buffer.from(f[2], 'hex').toString('utf8').replace(/^\/+/, ''), d);
    }
    return n;
  } finally { await send('\r\x02\x04').catch(() => {}); }
}
