// Attributes flash and RAM to symbols, and symbols to the sketch, a library or the core.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { SymbolItem } from '../shared/api';

const run = (exe: string, args: string[]) => new Promise<string>((ok, fail) =>
  execFile(exe, args, { maxBuffer: 256 * 1024 * 1024, windowsHide: true }, (e, out, err) => (e && !out ? fail(new Error(err || e.message)) : ok(out))));

/** Finds the toolchain's nm next to the compiler the core uses. */
export function nmPath(p: Record<string, string>): string | undefined {
  const dir = p['compiler.path'] ?? '';
  const names = ['compiler.size.cmd', 'compiler.objcopy.cmd', 'compiler.elf2hex.cmd', 'compiler.ar.cmd', 'compiler.c.cmd'].map((k) => p[k]).filter(Boolean);
  for (const n of names) {
    const exe = n.replace(/"/g, '').replace(/(gcc-ar|gcc|g\+\+|size|objcopy|ar)(\.exe)?$/, 'nm');
    if (!exe.endsWith('nm')) continue;
    for (const c of [path.join(dir, exe), exe]) for (const ext of ['.exe', '']) if (fs.existsSync(c + ext)) return c + ext;
  }
  return undefined;
}

function objects(dir: string): string[] {
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { recursive: true, encoding: 'utf8' }).filter((f) => /\.(o|a)$/.test(f)).map((f) => path.join(dir, f));
}

interface Entry { name: string; address: number; size: number; type: string; file?: string }
export function parseNm(out: string): Entry[] {
  const list: Entry[] = [];
  for (const l of out.split(/\r?\n/)) {
    const m = /^([0-9a-f]+) ([0-9a-f]+) (\S) ([^\t]+)(?:\t(.*?)(?::[\d?]+)?)?$/i.exec(l);
    if (m) list.push({ address: parseInt(m[1], 16), size: parseInt(m[2], 16), type: m[3], name: m[4], file: m[5]?.replace(/\\/g, '/') });
  }
  return list;
}

/** Owner from the source file in the debug information. This also works for link-time optimised cores (AVR). */
export function ownerOfFile(file: string | undefined, buildPath: string, sketch = ''): string | undefined {
  if (!file) return undefined;
  const low = (x: string) => x.replace(/\\/g, '/').toLowerCase(), f = low(file), b = low(buildPath);
  if (/\.(ino|pde)$/.test(f) || f.startsWith(b + '/sketch/') || (sketch && f.startsWith(low(sketch) + '/'))) return 'sketch';
  const lib = /\/libraries\/([^/]+)\//i.exec(file.replace(/\\/g, '/'));
  if (lib) return lib[1];
  return /\/(cores|variants)\//.test(f) ? 'core' : undefined;
}

/** Which source file every address comes from, in order: the text form of the debug line table. */
export function parseSources(out: string): { address: number; file: string }[] {
  const list: { address: number; file: string }[] = [];
  let file = '';
  for (const l of out.split(/\r?\n/)) {
    if (/^\S.*:$/.test(l)) { file = l.slice(0, -1).replace(/^CU: /, ''); continue; }
    const m = /^\S.*?\s+\d+\s+(0x[0-9a-f]+|0)(?:\s|$)/.exec(l);
    if (m && file) list.push({ address: Number(m[1]), file });
  }
  return list.map((x, i) => ({ x, i })).sort((a, b) => a.x.address - b.x.address || a.i - b.i).map(({ x }) => x);
}
/** Bytes per owner of one function; link-time optimisation merges code of several files into one. */
export function splitFunction(address: number, size: number, sources: { address: number; file: string }[], own: string, ownerOf: (file: string) => string | undefined): Map<string, number> {
  const parts = new Map<string, number>(), end = address + size;
  const add = (o: string, n: number) => { if (n > 0) parts.set(o, (parts.get(o) ?? 0) + n); };
  let at = address, owner = own, lo = 0, hi = sources.length;
  while (lo < hi) { const m = (lo + hi) >> 1; if (sources[m].address < address) lo = m + 1; else hi = m; }
  for (let i = lo; i < sources.length && sources[i].address < end; i++) { add(owner, sources[i].address - at); at = sources[i].address; owner = ownerOf(sources[i].file) ?? own; }
  add(owner, end - at);
  return parts;
}

export async function symbols(buildPath: string, props: Record<string, string>): Promise<SymbolItem[]> {
  const nm = nmPath(props);
  const elf = fs.readdirSync(buildPath).find((f) => f.endsWith('.elf'));
  if (!nm || !elf) throw new Error('NO_SYMBOL_TOOL');
  const owner = new Map<string, string>();
  const groups: [string, string[]][] = [['sketch', objects(path.join(buildPath, 'sketch'))]];
  const libs = path.join(buildPath, 'libraries');
  if (fs.existsSync(libs)) for (const l of fs.readdirSync(libs)) if (fs.statSync(path.join(libs, l)).isDirectory()) groups.push([l, objects(path.join(libs, l))]);
  groups.push(['core', objects(path.join(buildPath, 'core'))]);
  for (const [name, files] of groups) {
    // Stay well below the Windows command line limit.
    for (let i = 0; i < files.length; i += 60) {
      const out = await run(nm, ['--defined-only', '-S', ...files.slice(i, i + 60)]).catch(() => '');
      for (const s of parseNm(out)) if (!owner.has(s.name)) owner.set(s.name, name);
    }
  }
  const file = path.join(buildPath, elf);
  const list = async (...extra: string[]) => parseNm(await run(nm, ['-S', '--size-sort', '-r', ...extra, file]));
  const [a, b, where] = await Promise.all([list(), list('-C'), list('-l').catch(() => [])]);
  const sketch = props['build.source.path'] ?? '', dump = nm.replace(/nm(\.exe)?$/, 'objdump$1');
  const merged = Object.values(props).some((v) => v.includes('-flto')) && fs.existsSync(dump);
  // Some compilers write folder names with other letters in a broken way, so the project's own file names count too.
  const mine = path.join(buildPath, 'sketch'), names = new Set(fs.existsSync(mine) ? fs.readdirSync(mine, { recursive: true, encoding: 'utf8' }).map((f) => path.basename(f).toLowerCase()) : []);
  const from = (f: string) => ownerOfFile(f, buildPath, sketch) ?? (!/[\\/](packages|hardware|tools|include)[\\/]/i.test(f) && names.has(f.split(/[\\/]/).pop()!.toLowerCase()) ? 'sketch' : undefined);
  const sources = merged ? parseSources(await run(dump, ['--dwarf=decodedline', file]).catch(() => '')) : [];
  return a.flatMap((s, i): SymbolItem[] => {
    const t = s.type.toLowerCase();
    const item: SymbolItem = {
      name: b.length === a.length ? b[i].name : s.name, size: s.size,
      kind: t === 'b' || t === 'c' || t === 's' ? 'ram' : t === 'd' || t === 'g' ? 'both' : 'flash',
      owner: (where.length === a.length && where[i].file ? from(where[i].file!) : undefined) ?? owner.get(s.name) ?? 'toolchain',
    };
    if (t !== 't' && t !== 'w' || !sources.length) return [item];
    return [...splitFunction(s.address, s.size, sources, item.owner, from)].map(([o, size]) => ({ ...item, owner: o, size }));
  }).sort((x, y) => y.size - x.size);
}
