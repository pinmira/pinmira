// MicroPython projects, and the talk with a board that runs MicroPython (its "raw REPL").
// The same code talks to a real board over the serial line and to the simulated Pico.
import { say } from './lang';

const ext = (n: string) => n.slice(n.lastIndexOf('.') + 1).toLowerCase();
/** A folder with Python files and no Arduino sketch. */
export const isPython = (names: string[]) => names.some((n) => ext(n) === 'py') && !names.some((n) => /^(ino|pde)$/.test(ext(n)));
export const mainOf = (names: string[]) => names.find((n) => n === 'main.py') ?? names.find((n) => ext(n) === 'py');
/** What belongs on the board: not hidden files, history, built files and notes for people. */
export const forBoard = (path: string) => !path.split('/').some((p) => p.startsWith('.') || p === '__pycache__' || p === 'build') && !/\.(md|uf2|bin|hex|elf|pinmira-tmp)$/i.test(path);

export interface PyProblem { file: string; line: number; message: string }
/** File, line and text of an error report. `own` tells which of its files belong to the project: the deepest of them is shown. */
export function traceback(text: string, own: (file: string) => boolean = () => true): PyProblem | undefined {
  const at = [...text.matchAll(/File "([^"]+)", line (\d+)/g)].map((m) => ({ file: m[1], line: Number(m[2]) })), last = text.trim().split(/\r?\n/).filter((l) => l && !/^\s/.test(l) && !/^Traceback/.test(l)).at(-1);
  if (!last) return undefined;
  const p = at.filter((x) => own(x.file)).at(-1) ?? { file: '', line: 0 };
  return { ...p, message: last.trim() };
}

/** What the most common errors mean. */
const HINTS: [RegExp, string, string][] = [
  [/^IndentationError|unindent/, 'Satır başındaki boşluklar tutmuyor. Aynı bloktaki satırlar aynı sayıda boşlukla başlar; `:` ile biten satırdan sonraki satır içeriden başlar.', 'The spaces at the start of the line do not match. Lines of one block start with the same number of spaces, and the line after a `:` starts further in.'],
  [/^SyntaxError/, 'Bu satır Python kuralına uymuyor. Unutulan `:`, kapanmayan parantez ya da tırnak ara; hata bazen bir üst satırdadır.', 'This line breaks the rules of Python. Look for a missing `:`, an open bracket or quote; the mistake may be one line above.'],
  [/^NameError.*'?(\w+)'? isn't defined/, 'Bu ad henüz yok. Yazılışına bak; bir modülden geliyorsa başa `import` satırını ekle.', 'This name does not exist yet. Check the spelling; if it comes from a module, add the `import` line on top.'],
  [/^ImportError|no module named/, 'Bu modül kartta yok. Projendeki bir dosyaysa önce "Karta yaz"; değilse o kart için yazılmış modülü `lib` klasörüne koy.', 'The board does not have this module. If it is a file of your project, use "Write to board" first; otherwise put a module made for this board into the `lib` folder.'],
  [/^OSError: \[Errno 2\]|ENOENT/, 'Kartta böyle bir dosya yok.', 'There is no such file on the board.'],
  [/^OSError: \[Errno 5\]|EIO|ENODEV|^OSError: \[Errno 19\]/, 'Karta bağlı parça yanıt vermiyor. Kabloları, beslemeyi ve adresi kontrol et.', 'The part connected to the board does not answer. Check wires, supply and address.'],
  [/^OSError: \[Errno 28\]|ENOSPC/, 'Kartın dosya alanı doldu. Gereksiz dosyaları sil.', 'The file space of the board is full. Delete files that are not needed.'],
  [/^MemoryError/, 'Bellek yetmedi. Büyük listeleri küçült, işin bitince `gc.collect()` çağır.', 'Out of memory. Make big lists smaller and call `gc.collect()` when a job is done.'],
  [/^ZeroDivisionError/, 'Sıfıra bölme.', 'Division by zero.'],
  [/^IndexError/, 'Listede bu sırada eleman yok. İlk elemanın sırası 0, sonuncununki uzunluk eksi 1\'dir.', 'The list has no element at this place. The first one is number 0, the last one length minus 1.'],
  [/^KeyError/, 'Sözlükte bu anahtar yok.', 'The dictionary has no such key.'],
  [/^TypeError/, 'Türler uymuyor; örneğin sayı ile yazı toplanmaz. Sayıyı yazıya `str()`, yazıyı sayıya `int()` çevirir.', 'The types do not match; a number and a text cannot be added, for example. `str()` turns a number into text, `int()` a text into a number.'],
  [/^AttributeError/, 'Bu nesnede böyle bir ad yok. Yazılışına ve kartının bunu destekleyip desteklemediğine bak.', 'This object has no such name. Check the spelling and whether your board supports it.'],
  [/^ValueError/, 'Değer burada kullanılamıyor; örneğin kartta olmayan bir pin ya da sayıya çevrilemeyen bir yazı.', 'The value cannot be used here; for example a pin the board does not have, or a text that is no number.'],
  [/^KeyboardInterrupt/, 'Program durduruldu.', 'The program was stopped.'],
];
export function pyHint(message: string): string | undefined { const h = HINTS.find(([r]) => r.test(message)); return h && say(h[1], h[2]); }

const TABLE = Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
export const crc32 = (d: Uint8Array) => { let c = 0xffffffff; for (const b of d) c = TABLE[(c ^ b) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };

/** Prints path, size and checksum of every file, then the size of the file space. Works on boards with little memory. */
const LIST = `
import os
try:
 from binascii import crc32
except ImportError:
 crc32=None
def _w(d):
 for n in sorted(os.listdir(d or '/')):
  p=d+'/'+n
  try:
   s=os.stat(p)
  except OSError:
   continue
  if s[0]&0x4000:
   _w(p)
  else:
   c=0
   if crc32:
    with open(p,'rb') as f:
     while 1:
      b=f.read(256)
      if not b: break
      c=crc32(b,c)
   print(s[6],c&0xffffffff if crc32 else -1,p[1:])
_w('')
try:
 s=os.statvfs('/')
 print('SPACE',s[0]*s[3],s[1]*s[2])
except OSError:
 pass
del _w
`;
export interface BoardFile { path: string; size: number; /** CRC-32, or -1 where the board cannot tell. */ sum: number }
export interface Result { out: string; error: string }
interface Pipe { write(d: Uint8Array): unknown; /** Lets time pass, so the board can answer. */ pause(ms: number): Promise<void> | void; now(): number }

const latin = (s: string) => Uint8Array.from(s, (c) => c.charCodeAt(0)), text = (s: string) => new TextDecoder().decode(latin(s));
const quote = (s: string) => JSON.stringify(s).replace(/[\u007f-\uffff]/g, (c) => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));
const base64 = (d: Uint8Array) => btoa(String.fromCharCode(...d));

export class Repl {
  private got = '';
  private broken = '';
  private raw = true;
  constructor(private pipe: Pipe) {}
  feed(d: ArrayLike<number>) { let s = ''; for (let i = 0; i < d.length; i++) s += String.fromCharCode(d[i]); this.got += s; }
  /** The line was closed; everything that waits gives up. */
  fail(reason: string) { this.broken = reason; }

  /** Waits for `f` to find something in what the board sent, for at most `ms` without a new byte. */
  private async until<T>(f: (s: string) => T | undefined | false, ms: number): Promise<T> {
    let last = this.pipe.now(), n = this.got.length;
    for (;;) {
      if (this.broken) throw new Error(this.broken);
      const r = f(this.got); if (r !== undefined && r !== false) return r;
      if (this.got.length !== n) { n = this.got.length; last = this.pipe.now(); }
      if (this.pipe.now() - last > ms) throw new Error('PYTHON_SILENT');
      await this.pipe.pause(4);
    }
  }
  private take(n: number) { const s = this.got.slice(0, n); this.got = this.got.slice(n); return s; }
  private send(s: string) { return this.pipe.write(latin(s)); }

  /** Stops the program and opens the raw REPL. A program that catches the stop needs several tries. */
  async enter(): Promise<void> {
    for (let i = 0; ; i++) {
      this.got = ''; await this.send('\r\x03\x03'); await this.pipe.pause(80); this.got = ''; await this.send('\r\x01');
      try { await this.until((s) => s.endsWith('raw REPL; CTRL-B to exit\r\n>'), 700); this.got = ''; return; } catch (e) { if (this.broken || i >= 5) throw e; }
    }
  }
  /** Clears all variables and modules, without starting main.py. */
  async fresh() { this.got = ''; await this.send('\x04'); await this.until((s) => /soft reboot[^]*raw REPL; CTRL-B to exit\r\n>$/.test(s), 6000); this.got = ''; }
  /** Back to the prompt for people. */
  async leave() { await this.send('\r\x02'); }
  /** Restarts MicroPython; boot.py and main.py run. */
  async restart() { await this.send('\r\x02'); await this.pipe.pause(60); await this.send('\x04'); }
  /** Stops the program without a wait for its end. */
  async stop() { await this.send('\x03\x03'); }

  /** Runs a program. `out` gets its output as it comes; `ms` is the longest silence, 0 for none. */
  async exec(code: string, o: { ms?: number; out?: (d: Uint8Array) => void; started?: () => void } = {}): Promise<Result> {
    const quiet = o.ms === 0 ? Infinity : o.ms ?? 10000, all = new TextEncoder().encode(code); let plain = !this.raw;
    if (!plain) {
      // "Raw paste": the board says how much it can take, so nothing is lost at any speed.
      this.got = ''; await this.send('\x05A\x01');
      const a = await this.until((s) => (s.startsWith('R\x01') ? s.length >= 4 && 'yes' : s.startsWith('R\x00') || s.startsWith('ra') ? 'no' : undefined), 2000);
      if (a === 'no') { this.raw = false; plain = true; await this.until((s) => s.startsWith('R\x00') || s.endsWith('>'), 1000).catch(() => {}); } else {
        const w = this.take(4), size = w.charCodeAt(2) | (w.charCodeAt(3) << 8); let room = size, i = 0, ended = false;
        while (i < all.length && !ended) {
          while (this.got && !ended) { const c = this.take(1); if (c === '\x01') room += size; else if (c === '\x04') { await this.send('\x04'); ended = true; } }
          if (ended) break;
          if (!room) { await this.until((s) => s.length > 0, 5000); continue; }
          const n = Math.min(room, all.length - i, 256); await this.pipe.write(all.subarray(i, i + n)); i += n; room -= n; if (n === 256 || !room) await this.pipe.pause(1);
        }
        if (!ended) { await this.send('\x04'); await this.until((s) => s.includes('\x04'), 10000); this.take(this.got.indexOf('\x04') + 1); }
      }
    }
    if (plain) {
      this.got = '';
      for (let i = 0; i < all.length; i += 128) { await this.pipe.write(all.subarray(i, i + 128)); await this.pipe.pause(12); }
      await this.send('\x04'); await this.until((s) => s.startsWith('OK'), 10000); this.take(2);
    }
    o.started?.();
    // Output up to the first mark, the error report up to the second, then ">".
    let out = '', done = false;
    await this.until((s) => {
      const end = s.indexOf('\x04'), part = end < 0 ? s : s.slice(0, end);
      if (part) { this.take(part.length); if (o.out) o.out(latin(part)); else out += part; }
      done = end >= 0; return done;
    }, quiet);
    this.take(1);
    const error = await this.until((s) => { const m = /^([^\x04]*)\x04>/.exec(s); return m ? { text: m[1], n: m[0].length } : undefined; }, 5000); this.take(error.n);
    return { out: text(out), error: text(error.text) };
  }
  /** For our own small programs: an error on the board becomes one here. */
  private async ask(code: string, ms?: number): Promise<string> {
    const r = await this.exec(code, { ms }); if (r.error.trim()) throw new Error('PYTHON_BOARD ' + (traceback(r.error)?.message ?? r.error.trim())); return r.out;
  }

  async list(): Promise<{ files: BoardFile[]; free: number; space: number }> {
    const files: BoardFile[] = []; let free = 0, space = 0;
    for (const l of (await this.ask(LIST, 30000)).split(/\r?\n/)) {
      const f = /^(\d+) (-?\d+) (.+)$/.exec(l), s = /^SPACE (\d+) (\d+)$/.exec(l); if (s) { free = Number(s[1]); space = Number(s[2]); } else if (f) files.push({ path: f[3], size: Number(f[1]), sum: Number(f[2]) });
    }
    return { files, free, space };
  }
  /** Writes a file under another name first, so a pulled cable never leaves half a program. */
  async put(path: string, d: Uint8Array): Promise<void> {
    const to = '/' + path.replace(/^\/+/, ''), dirs = to.split('/').slice(1, -1).map((_, i, l) => '/' + l.slice(0, i + 1).join('/')), tmp = to + '.new';
    await this.ask(`import os\nfrom binascii import a2b_base64 as _b\n${dirs.map((x) => `try:\n os.mkdir(${quote(x)})\nexcept OSError:\n pass\n`).join('')}_f=open(${quote(tmp)},'wb')`);
    try {
      for (let i = 0; i < d.length; i += 768) { const part: string[] = []; for (let j = i; j < Math.min(d.length, i + 768); j += 192) part.push(`_f.write(_b('${base64(d.subarray(j, Math.min(d.length, j + 192, i + 768)))}'))`); await this.ask(part.join('\n')); }
      await this.ask(`_f.close()\ndel _f\ntry:\n os.remove(${quote(to)})\nexcept OSError:\n pass\nos.rename(${quote(tmp)},${quote(to)})`);
    } catch (e) { await this.ask(`try:\n _f.close()\n os.remove(${quote(tmp)})\nexcept Exception:\n pass`).catch(() => {}); throw e; }
  }
  async get(path: string): Promise<Uint8Array> {
    const s = await this.ask(`from binascii import hexlify as _h\nwith open(${quote('/' + path.replace(/^\/+/, ''))},'rb') as _f:\n while 1:\n  _d=_f.read(128)\n  if not _d: break\n  print(_h(_d).decode())\ndel _f,_d`, 15000), h = s.replace(/\s+/g, ''); if (h.length % 2 || /[^0-9a-f]/i.test(h)) throw new Error('PYTHON_READ'); // Something else was printed in between.
    return Uint8Array.from({ length: h.length / 2 }, (_, i) => parseInt(h.slice(i * 2, i * 2 + 2), 16));
  }
  async remove(path: string) { await this.ask(`import os\nos.remove(${quote('/' + path.replace(/^\/+/, ''))})`); }
  /** Sets the clock (local time) and reads it back. The order of the numbers is that of machine.RTC. */
  async clock(now: Date): Promise<string> {
    const n = [now.getFullYear(), now.getMonth() + 1, now.getDate(), (now.getDay() + 6) % 7, now.getHours(), now.getMinutes(), now.getSeconds(), 0];
    const m = /CLOCK (\d+) (\d+) (\d+) (\d+) (\d+) (\d+)/.exec(await this.ask(`import machine,time\nmachine.RTC().datetime((${n.join(',')}))\nprint('CLOCK','%d %d %d %d %d %d'%tuple(time.localtime()[:6]))`)); if (!m) throw new Error('PYTHON_SILENT');
    const [y, mo, d, ...t] = m.slice(1).map((x) => x.padStart(2, '0')); return `${y}-${mo}-${d} ${t.join(':')}`;
  }
  /** Name of the board and version, as MicroPython tells them. */
  async about(): Promise<{ machine: string; release: string; platform: string }> { const [machine = '', release = '', platform = ''] = (await this.ask('import sys,os\n_u=os.uname()\nprint(_u.machine)\nprint(_u.release)\nprint(sys.platform)')).split(/\r?\n/); return { machine, release, platform }; }
}

/** Lines that stand between a program and the output people want to see: what MicroPython itself prints. */
export const PROMPT = />>> $/;
