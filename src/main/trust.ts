// A project can bring its own compiler options and package addresses in sketch.yaml. Some of them
// start other programs, and the code checker uses them as soon as the project is opened. Such a
// project is only used after the user agreed; ordinary projects never ask.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { parseDocument } from 'yaml';
import { projectFile, readFlags } from './project';

/** Options that only change how code is compiled. Everything else counts as a risk. */
const SAFE = /^(-I.+|-D[\w]+(=.*)?|-U\w+|-W(?![lap],)[\w-]+(=[\w-]+)?|-w|-O[0-3sgz]?|-Ofast|-g[0-3]?|-std=[\w+:]+|-pedantic(-errors)?|-f(?!plugin|profile|dump|sanitize|use-ld|auto-profile)[a-z][\w-]*|-m[a-z][\w-]*(=[\w.+-]+)?)$/;
/** Splits like a shell does, so quotes cannot hide an option. */
export function splitFlags(flags: string): string[] {
  const out: string[] = []; let now = '', quote = '', any = false;
  for (const c of flags) {
    if (quote) { if (c === quote) quote = ''; else now += c; } else if (c === '"' || c === "'") { quote = c; any = true; } else if (/\s/.test(c)) { if (now || any) out.push(now); now = ''; any = false; } else now += c;
  }
  if (now || any) out.push(now);
  return out;
}
// Braces are filled in by the engine from other settings, so what comes out cannot be judged here.
export const riskyFlags = (flags: string) => splitFlags(flags).filter((f) => !SAFE.test(f) || /[{}\r\n]/.test(f));
/** Writes the flags so that the engine splits them exactly as splitFlags did: it knows quotes only around a whole flag. */
export const engineFlags = (flags: string) => splitFlags(flags).map((f) => {
  if (!/[\s"']/.test(f)) return f;
  const q = !f.includes('"') ? '"' : !f.includes("'") ? "'" : '';
  if (!q) throw new Error('FLAG_QUOTES');
  return q + f + q;
}).join(' ');

const read = (f: string) => { try { return fs.readFileSync(f, 'utf8'); } catch { return ''; } };
/** Files next to the sketch that some board packages hand to the compiler. */
function optionFiles(dir: string): string[] {
  const out: string[] = [];
  let names: string[] = []; try { names = fs.readdirSync(dir); } catch { /* No folder, no risk. */ }
  for (const n of names) {
    if (/^build[_.]opt(\.h)?$/i.test(n)) out.push(...riskyFlags(read(path.join(dir, n)).replace(/\/\*[\s\S]*?\*\/|\/\/.*$/gm, ' ')).map((x) => `${n} ${x}`));
    else if (/\.globals\.h$/i.test(n) && /@create-file/i.test(read(path.join(dir, n)))) out.push(`${n} @create-file`);
    else if (/^(platform|boards|programmers)(\.local)?\.txt$/i.test(n)) out.push(n);
  }
  return out;
}

/** What the user has to agree to before this project is built. `known` are the package addresses in the settings. */
export function risks(dir: string, known: string[]): string[] {
  const f = projectFile(dir), out = [...riskyFlags(readFlags(dir)).map((x) => 'flag ' + x), ...optionFiles(dir).map((x) => 'file ' + x)];
  const text = fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : '';
  if (text) {
    // The engine reads this file with another parser, so every address counts, wherever it stands and however it got there.
    const doc = parseDocument(text, { merge: true }), seen = new Set<unknown>();
    const walk = (v: unknown, key = '') => {
      if (typeof v === 'string') {
        if ((/url/i.test(key) || /^\s*[a-z][a-z0-9+.-]*:\/\//i.test(v)) && !known.includes(v) && !/^https:\/\/downloads\.arduino\.cc\//.test(v)) out.push('url ' + v);
        if (key === 'dir') for (const l of read(path.join(path.resolve(dir, v), 'library.properties')).split(/\r?\n/)) if (/^\s*(ldflags|precompiled)\s*=/i.test(l) && !/=\s*(false)?\s*$/i.test(l)) out.push(`library ${v} ${l.trim()}`);
      } else if (v && typeof v === 'object' && !seen.has(v)) { seen.add(v); for (const [k, x] of Object.entries(v)) walk(x, Array.isArray(v) ? key : k); }
    };
    walk(doc.toJS());
    if (/(^|[\s{,])<<\s*:/m.test(text) || /^\s*---\s*$[\s\S]*^\s*---\s*$/m.test(text)) out.push('sketch.yaml <<');
  }
  return [...new Set(out)];
}
/** Agreement is bound to exactly these risks, so a later change of the file asks again. */
export const mark = (list: string[]) => crypto.createHash('sha256').update([...list].sort().join('\n')).digest('hex').slice(0, 24);
