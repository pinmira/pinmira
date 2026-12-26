// Turns the engine's compile database into commands that clangd understands, one per
// file of the project. The user's .ino files are given to clangd as they are, so no
// line mapping is needed: each tab gets Arduino.h, the generated prototypes and the
// tabs before it as forced includes.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

export interface Entry { directory: string; file: string; arguments: string[] }
export interface Toolchain { target: string; version: string; includes: string[]; macros: string[] }

/** Splits a response file the way GCC does. */
export function splitArgs(s: string): string[] {
  const out: string[] = [];
  let cur = '', quote = '', any = false;
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (c === '\\' && quote !== "'" && i + 1 < s.length && /["'\\\s]/.test(s[i + 1])) { cur += s[++i]; any = true; }
    else if (quote) { if (c === quote) quote = ''; else cur += c; }
    else if (c === '"' || c === "'") { quote = c; any = true; }
    else if (/\s/.test(c)) { if (any) out.push(cur); cur = ''; any = false; }
    else { cur += c; any = true; }
  }
  if (any) out.push(cur);
  return out;
}

const PAIR = new Set(['-I', '-D', '-U', '-isystem', '-include', '-imacros', '-iprefix', '-iwithprefix', '-iwithprefixbefore', '-idirafter', '-iquote']);
/** Keeps only flags that change how source code is read; clang rejects many GCC-only ones. */
export function readableFlags(args: string[], clang: string, depth = 0): string[] {
  const out: string[] = [];
  let prefix = '';
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a.startsWith('@') && depth < 4) {
      let text = '';
      try { text = fs.readFileSync(a.slice(1), 'utf8'); } catch { continue; }
      out.push(...readableFlags([...(prefix ? ['-iprefix', prefix] : []), ...splitArgs(text)], clang, depth + 1));
      continue;
    }
    const joined = [...PAIR].sort((x, y) => y.length - x.length).find((p) => a.startsWith(p));
    if (joined) {
      const value = a === joined ? args[++i] : a.slice(joined.length);
      if (value === undefined) break;
      if (joined === '-iprefix') prefix = value;
      else if (joined === '-iwithprefixbefore') out.push('-I' + prefix + value);
      else if (joined === '-iwithprefix') out.push('-idirafter', prefix + value);
      else if (joined.length > 2) out.push(joined, value); else out.push(joined + value);
    } else if (a.startsWith('-std=')) out.push(a.replace(/(\+\+)23$/, '$12b').replace(/(\+\+)26$/, '$12c'));
    else if (/^-march=rv/.test(a)) out.push(a.replace(/_.*/, ''));
    else if (/^-(mmcu|mcpu|march|mfpu|mfloat-abi|mabi|mthumb)\b/.test(a) && !/xtensa/.test(clang)) out.push(a);
    else if (/^-f(no-)?(exceptions|rtti|short-enums|signed-char|unsigned-char|char8_t|coroutines)$/.test(a)) out.push(a);
  }
  return out;
}

const cache = new Map<string, Toolchain>();
/** Asks the compiler for its target, version and built-in include folders. */
export function toolchain(exe: string, flags: string[]): Promise<Toolchain> {
  const key = exe + '|' + flags.join(' ');
  const hit = cache.get(key);
  if (hit) return Promise.resolve(hit);
  return new Promise((ok) => {
    const p = execFile(exe, [...flags, '-E', '-dM', '-v', '-x', 'c++', '-'], { windowsHide: true, timeout: 20000, maxBuffer: 32 * 1024 * 1024 }, (_e, out, err) => {
      const list = /#include <\.\.\.> search starts here:\r?\n([\s\S]*?)End of search list/.exec(err)?.[1] ?? '';
      const t = { target: /^Target: (\S+)/m.exec(err)?.[1] ?? '', version: /gcc version (\d+\.\d+\.\d+)/.exec(err)?.[1] ?? '', includes: list.split(/\r?\n/).map((l) => l.trim()).filter(Boolean).map((l) => path.normalize(l)), macros: [...out.matchAll(/^#define (__AVR\w*) (.*)$/gm)].map((m) => `${m[1]}=${m[2].trim()}`) };
      if (t.target) cache.set(key, t);
      ok(t);
    });
    p.stdin?.on('error', () => {});
    p.stdin?.end();
  });
}
/** One chip per AVR architecture that every clang knows. */
const AVR_CHIP: Record<string, string> = { 1: 'at90s1200', 2: 'at90s8515', 25: 'attiny85', 3: 'at43usb355', 31: 'atmega103', 35: 'attiny167', 4: 'atmega88', 5: 'atmega328p', 51: 'atmega1284p', 6: 'atmega2560', 100: 'attiny10', 102: 'atxmega32a4', 103: 'attiny1614', 104: 'atxmega64a3', 105: 'atxmega64a1', 106: 'atxmega128a3', 107: 'atxmega128a1' };
/** Clang lacks newer AVR chips, so it gets a relative of the chip plus GCC's own chip macros. */
export function avrFlags(macros: string[]): string[] {
  const chip = AVR_CHIP[macros.find((m) => m.startsWith('__AVR_ARCH__='))?.split('=')[1] ?? ''];
  if (!chip) return [];
  const own = '__AVR_' + chip.replace(/^at(mega|tiny|xmega)?/, (_x, k) => (k ? 'AT' + k : 'AT')).replace(/(\d)([a-z]\d?)$/, (_x, d, l) => d + l.toUpperCase()) + '__';
  return ['-mmcu=' + chip, '-U' + own, '-Wno-macro-redefined', '-Wno-builtin-macro-redefined', ...macros.map((m) => '-D' + m)];
}
/** Clang has no stable Xtensa support; a 32-bit RISC-V target has the same type sizes. */
const clangTarget = (t: string) => (/^xtensa/.test(t) ? 'riscv32-unknown-elf' : t);

export interface Generated { tabs: string[]; prototypes: string[]; skipped: string[] }
/** Reads the engine's merged .ino.cpp: tab order and the prototypes it added. */
export function readGenerated(cpp: string): Generated {
  const lines = cpp.split(/\r?\n/), tabs: string[] = [], prototypes: string[] = [], skipped: string[] = [];
  const own = new Set([...cpp.matchAll(/\b(?:struct|class|union|enum(?:\s+(?:class|struct))?)\s+([A-Za-z_]\w*)/g), ...cpp.matchAll(/\btypedef\b[^;{}]*?\b([A-Za-z_]\w*)\s*;/g), ...cpp.matchAll(/\}\s*([A-Za-z_]\w*)\s*;/g), ...cpp.matchAll(/\busing\s+([A-Za-z_]\w*)\s*=/g)].map((m) => m[1]));
  for (let i = 0; i < lines.length; i++) {
    const m = /^#line (\d+) "(.*)"$/.exec(lines[i]);
    if (!m) continue;
    const file = m[2].replace(/\\\\/g, '\\'), next = lines[i + 1] ?? '';
    if (m[1] === '1' && !tabs.includes(file)) tabs.push(file);
    if (!/^[^#].*\)\s*;\s*$/.test(next) || /[{}=]/.test(next) || !/^#line /.test(lines[i + 2] ?? '')) continue;
    // A prototype that uses a type from the sketch cannot stand before that type.
    if ((next.match(/[A-Za-z_]\w*/g) ?? []).some((w) => own.has(w))) skipped.push(/([A-Za-z_]\w*)\s*\(/.exec(next)?.[1] ?? '');
    else prototypes.push(next);
  }
  return { tabs, prototypes, skipped };
}

export interface Commands { commands: Map<string, string[]>; directory: string; skipped: string[]; tabs: string[] }
export async function projectCommands(sketch: string, buildPath: string): Promise<Commands> {
  const db: Entry[] = JSON.parse(fs.readFileSync(path.join(buildPath, 'compile_commands.json'), 'utf8'));
  const root = path.join(buildPath, 'sketch');
  const main = db.find((e) => /\.ino\.cpp$/i.test(e.file) && path.dirname(e.file).toLowerCase() === root.toLowerCase());
  if (!main) throw new Error('No compile database');
  const g = readGenerated(fs.readFileSync(main.file, 'utf8')), header = path.join(buildPath, 'pinmira_prototypes.h');
  fs.writeFileSync(header, `#pragma once\n${g.prototypes.join('\n')}\n`);
  const commands = new Map<string, string[]>();
  const base = async (e: Entry, cpp: boolean) => {
    const exe = e.arguments[0], probe = e.arguments.filter((a) => /^-(mmcu|mcpu|march|mthumb|mfloat-abi|mfpu|mabi)/.test(a));
    const t = await toolchain(exe, probe), target = clangTarget(t.target);
    return ['clang' + (cpp ? '++' : ''), '--target=' + target, ...(t.version ? ['-fgnuc-version=' + t.version] : []), ...readableFlags(e.arguments.slice(1), t.target).filter((a) => !(t.macros.length && a.startsWith('-mmcu='))), ...avrFlags(t.macros),
      ...t.includes.flatMap((d) => ['-isystem', d]), '-ffreestanding', '-Wall', '-Wextra', '-Wno-unknown-warning-option', '-Wno-unknown-attributes', '-Wno-ignored-attributes', '-Wno-keyword-macro', '-Qunused-arguments', '-ferror-limit=0'];
  };
  const args = await base(main, true);
  g.tabs.forEach((f, i) => commands.set(f, [...args, '-xc++', '-include', 'Arduino.h', '-include', header, ...g.tabs.slice(0, i).flatMap((x) => ['-include', x]), '-c', f]));
  for (const e of db) {
    const rel = path.relative(root, e.file);
    if (e === main || rel.startsWith('..') || path.isAbsolute(rel)) continue;
    const own = path.join(sketch, rel), cpp = !/\.c$/i.test(rel);
    if (fs.existsSync(own)) commands.set(own, [...await base(e, cpp), '-I' + path.dirname(own), cpp ? '-xc++' : '-xc', '-c', own]);
  }
  const headers = (dir: string, deep: boolean) => {
    if (!fs.existsSync(dir)) return;
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      const f = path.join(dir, e.name);
      if (e.isDirectory()) { if (deep) headers(f, true); } else if (/\.(h|hpp|hh)$/i.test(e.name)) commands.set(f, [...args, '-xc++-header', '-include', 'Arduino.h', '-c', f]);
    }
  };
  headers(sketch, false);
  headers(path.join(sketch, 'src'), true);
  return { commands, directory: buildPath, skipped: g.skipped, tabs: g.tabs };
}
