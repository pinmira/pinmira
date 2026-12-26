import fs from 'node:fs';
import path from 'node:path';
import type { FileNode, SearchHit } from '../shared/api';
import type { Example } from '../shared/examples';

const SKIP = new Set(['.git', 'node_modules', '.vscode', '.idea']);
const TEXT = /\.(ino|pde|c|cc|cpp|cxx|h|hh|hpp|hxx|s|ya?ml|json|txt|md|csv|ini|cfg|properties|py|js|ts|html|css|xml|ld)$/i;

export function tree(dir: string, depth = 0): FileNode[] {
  if (depth > 8) return [];
  return fs.readdirSync(dir, { withFileTypes: true })
    .filter((e) => !SKIP.has(e.name) && !e.name.endsWith('.pinmira-tmp'))
    .map((e): FileNode => {
      const p = path.join(dir, e.name);
      return e.isDirectory() ? { name: e.name, path: p, dir: true, children: tree(p, depth + 1) } : { name: e.name, path: p, dir: false };
    })
    .sort((a, b) => Number(b.dir) - Number(a.dir) || a.name.localeCompare(b.name, undefined, { numeric: true }));
}

export function readText(file: string): string {
  if (fs.statSync(file).size > 5 * 1024 * 1024) throw new Error('FILE_TOO_BIG');
  const b = fs.readFileSync(file);
  if (b.subarray(0, 8000).includes(0)) throw new Error('BINARY_FILE');
  return decode(b);
}

// Older projects are often saved in the Windows code page instead of UTF-8. Read as UTF-8, their
// letters would be destroyed by the next save, so such a file is read and written in its own code page.
const utf8 = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true });
export const legacyPage = (locale: string) => (/^(tr|az)/i.test(locale) ? 'windows-1254' : /^(ru|uk|bg|sr|mk|be)/i.test(locale) ? 'windows-1251' : /^(pl|cs|sk|hu|hr|sl|ro|bs)/i.test(locale) ? 'windows-1250' : /^el/i.test(locale) ? 'windows-1253' : 'windows-1252');
let page = legacyPage(Intl.DateTimeFormat().resolvedOptions().locale);
export const setLocale = (locale: string) => { page = legacyPage(locale); };
const isUtf8 = (b: Buffer) => { try { utf8.decode(b); return true; } catch { return false; } };
export const decode = (b: Buffer) => (isUtf8(b) ? b.toString('utf8') : new TextDecoder(page).decode(b));
/** Keeps the code page of the file that is replaced, unless the new text has letters it cannot hold. */
export function encode(text: string, old?: Buffer): Buffer {
  if (!old || isUtf8(old)) return Buffer.from(text, 'utf8');
  const table = new Map([...new TextDecoder(page).decode(Uint8Array.from({ length: 256 }, (_, i) => i))].map((c, i) => [c, i]));
  const bytes = [...text].map((c) => table.get(c));
  return bytes.includes(undefined) ? Buffer.from(text, 'utf8') : Buffer.from(bytes as number[]);
}

/** Writes next to the target, then swaps, so a crash never leaves half a file. Virus scanners, OneDrive and the search index of Windows
 *  hold files for a moment, so the swap is tried again. With `direct` a file that stays blocked is written in place as the last way. */
export function swapIn(file: string, data: string | Buffer, o: { tmp: string; direct: boolean }) {
  try {
    fs.writeFileSync(o.tmp, data);
    for (let i = 0; ; i++) {
      try { fs.renameSync(o.tmp, file); return; } catch (e) {
        if (i >= 7 || !/^(EPERM|EACCES|EBUSY)$/.test((e as NodeJS.ErrnoException).code ?? '')) throw e;
        Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 40);
      }
    }
  } catch (e) {
    try { fs.rmSync(o.tmp, { recursive: true, force: true, maxRetries: 5, retryDelay: 40 }); } catch { /* The next write uses the same name. */ }
    if (!o.direct || /ENOSPC/.test(String(e))) throw e;
    fs.writeFileSync(file, data);
  }
}
/** The editor evens out line ends and drops the byte order mark; that alone is no change. */
const even = (s: string) => s.replace(/^\ufeff/, '').replace(/\r\n?/g, '\n');
export function writeText(file: string, text: string, expected?: string) {
  const old = fs.existsSync(file) ? fs.readFileSync(file) : undefined;
  // Another program changed the file after it was read here; the user decides which text stays.
  if (expected !== undefined && old && even(decode(old)) !== even(expected)) throw new Error('CHANGED_ON_DISK');
  if (old) fs.accessSync(file, fs.constants.W_OK); // A rename would silently replace a read-only file.
  const mark = old && old[0] === 0xef && old[1] === 0xbb && old[2] === 0xbf && text[0] !== '\ufeff' ? '\ufeff' : '';
  swapIn(file, encode(mark + text, old), { tmp: file + '.pinmira-tmp', direct: true });
}

/** Copies an example out of a library, so trying it never changes the library itself. */
export function copyExample(from: string, to: string): string {
  const name = path.basename(from);
  let dir = path.join(to, name);
  for (let i = 2; fs.existsSync(dir); i++) dir = path.join(to, `${name}_${i}`);
  fs.cpSync(from, dir, { recursive: true });
  const main = path.join(dir, name + '.ino'), now = path.join(dir, path.basename(dir) + '.ino');
  if (main !== now && fs.existsSync(main)) fs.renameSync(main, now); // The main file has the name of its folder.
  return dir;
}

/** Writes a built-in example as a new project. */
export function writeExample(e: Example, to: string): string {
  let dir = path.join(to, e.name);
  for (let i = 2; fs.existsSync(dir); i++) dir = path.join(to, `${e.name}_${i}`);
  e.files.forEach((f, i) => { const file = path.join(dir, i ? f.name : e.python ? 'main.py' : path.basename(dir) + '.ino'); fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, f.text); });
  return dir;
}
/** Copies a project under a new name. History and built files stay behind. */
export function saveAs(from: string, to: string): string {
  const name = path.basename(to), rel = path.relative(from, to);
  if (!/^[A-Za-z0-9_][A-Za-z0-9_.-]{0,62}$/.test(name)) throw new Error('INVALID_SKETCH_NAME');
  if (!rel || (!rel.startsWith('..') && !path.isAbsolute(rel))) throw new Error('SAVE_INSIDE');
  if (fs.existsSync(to) && fs.readdirSync(to).length) throw new Error('EXISTS');
  fs.cpSync(from, to, { recursive: true, filter: (f) => !/^(\.git|build)([\\/]|$)/.test(path.relative(from, f)) });
  for (const x of ['.ino', '.pde']) { const old = path.join(to, path.basename(from) + x); if (fs.existsSync(old)) fs.renameSync(old, path.join(to, name + '.ino')); }
  return to;
}
/** Folders that hold a project: an .ino file with the name of the folder. */
export function sketchbook(dir: string, depth = 0): { name: string; path: string; changed: number }[] {
  if (depth > 3 || !fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    if (!e.isDirectory() || e.name.startsWith('.') || (!depth && /^(libraries|hardware|tools)$/i.test(e.name))) return [];
    const p = path.join(dir, e.name), ino = path.join(p, e.name + '.ino'), main = fs.existsSync(ino) ? ino : path.join(p, 'main.py');
    try { return fs.existsSync(main) ? [{ name: e.name, path: p, changed: fs.statSync(main).mtimeMs }] : sketchbook(p, depth + 1); } catch { return []; }
  }).sort((a, b) => b.changed - a.changed);
}

/** Copies the built program out of the work folder. */
export function exportProgram(buildPath: string, sketch: string, fqbn: string): { dir: string; files: string[] } {
  const dir = path.join(sketch, 'build', fqbn.split(':').slice(0, 3).join('.'));
  const files = fs.readdirSync(buildPath).filter((f) => /\.(hex|bin|elf|uf2|eep|map|csv)$/i.test(f));
  if (!files.length) throw new Error('NO_PROGRAM');
  fs.mkdirSync(dir, { recursive: true });
  for (const f of files) fs.copyFileSync(path.join(buildPath, f), path.join(dir, f));
  return { dir, files };
}

const pattern = (query: string, o: { regex: boolean; matchCase: boolean }, flags = '') => new RegExp(o.regex ? query : query.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), flags + (o.matchCase ? '' : 'i'));
/** Replaces line by line, so exactly the places the search shows are changed. */
export function replace(dir: string, query: string, o: { regex: boolean; matchCase: boolean }, text: string, only?: string): { files: number; places: number } {
  const re = pattern(query, o, 'g'), done = { files: 0, places: 0 };
  if (!query || re.test('')) throw new Error('EMPTY_PATTERN'); // It would match between all letters.
  const walk = (nodes: FileNode[]) => {
    for (const n of nodes) {
      if (n.dir) { walk(n.children ?? []); continue; }
      if (!TEXT.test(n.name) || (only && path.resolve(only) !== path.resolve(n.path)) || fs.statSync(n.path).size > 2e6) continue;
      const old = decode(fs.readFileSync(n.path)); let places = 0;
      const next = old.split(/(\r?\n)/).map((l, i) => { if (i % 2) return l; re.lastIndex = 0; const hits = l.match(re)?.length ?? 0; places += hits; return hits ? (o.regex ? l.replace(re, text) : l.replace(re, () => text)) : l; }).join('');
      if (places && next !== old) { writeText(n.path, next, old); done.files++; done.places += places; }
    }
  };
  walk(tree(dir));
  return done;
}
export function search(dir: string, query: string, o: { regex: boolean; matchCase: boolean }): SearchHit[] {
  if (!query) return [];
  const re = pattern(query, o);
  const hits: SearchHit[] = [];
  const walk = (nodes: FileNode[]) => {
    for (const n of nodes) {
      if (hits.length >= 1000) return;
      if (n.dir) { walk(n.children ?? []); continue; }
      if (!TEXT.test(n.name) || fs.statSync(n.path).size > 2e6) continue;
      decode(fs.readFileSync(n.path)).split(/\r?\n/).forEach((text, i) => {
        if (hits.length < 1000 && re.test(text)) hits.push({ file: n.path, line: i + 1, text: text.trim().slice(0, 300) });
      });
    }
  };
  walk(tree(dir));
  return hits;
}

/** A MicroPython project is a folder with a main.py; the board starts this file by itself. */
export function newPython(dir: string) {
  const name = path.basename(dir), main = path.join(dir, 'main.py');
  if (!/^[A-Za-z0-9_][A-Za-z0-9_.-]{0,62}$/.test(name)) throw new Error('INVALID_SKETCH_NAME');
  if (fs.existsSync(dir) && fs.readdirSync(dir).length) throw new Error('EXISTS');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(main, 'import time\n\nn = 0\nwhile True:\n    print("n:", n)\n    n += 1\n    time.sleep(1)\n');
}
export function newSketch(dir: string, template = '') {
  const name = path.basename(dir);
  if (!/^[A-Za-z0-9_][A-Za-z0-9_.-]{0,62}$/.test(name)) throw new Error('INVALID_SKETCH_NAME');
  const main = path.join(dir, name + '.ino');
  if (fs.existsSync(main)) throw new Error('EXISTS');
  if (template && !fs.existsSync(template)) throw new Error('NO_TEMPLATE');
  fs.mkdirSync(dir, { recursive: true });
  if (template) { fs.copyFileSync(template, main); return; }
  fs.writeFileSync(main, 'void setup() {\n  Serial.begin(115200);\n}\n\nvoid loop() {\n\n}\n');
}
