// Some board packages keep their files at the top of the archive instead of inside one folder. The old
// Arduino IDE took them, the engine does not. The tools of such a package are installed by the engine; the
// files of the board package are put in place here, after the same check of size and checksum.
import crypto from 'node:crypto';
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

/** What the app does for packages that do not work with the engine as they are (resources/repairs.json). */
export interface Repair { needs?: string[]; lists?: string[]; properties?: string[]; c?: boolean; own?: boolean; hide?: string[]; gone?: boolean; patch?: [file: string, from: string, to: string][] }
let repairs: Record<string, Repair> | undefined;
export function repairOf(file: string, id: string): Repair { repairs ??= JSON.parse(fs.readFileSync(file, 'utf8')) as Record<string, Repair>; return Object.hasOwn(repairs, id) && typeof repairs[id] === 'object' ? repairs[id] : {}; }

/** Other addresses of files that are gone, by checksum. */
export function mirrorsOf(file: string): Record<string, string> { return ((JSON.parse(fs.readFileSync(file, 'utf8')) as { mirrors?: Record<string, string> }).mirrors) ?? {}; }
/** Checksums of files whose list has none, by address. */
export function sumsOf(file: string): Record<string, [string, number]> { return ((JSON.parse(fs.readFileSync(file, 'utf8')) as { sums?: Record<string, [string, number]> }).sums) ?? {}; }
/** Boards that are built with the core of another package ("build.core=arduino:arduino") need that package, but do not say so. */
export function borrowed(boards: string, id: string): string[] {
  const [vendor, arch] = id.split(':'), out = new Set<string>();
  for (const m of boards.matchAll(/^[^#=\n]*(?:build\.core|build\.variant|upload\.tool(?:\.\w+)?|bootloader\.tool(?:\.\w+)?|program\.tool(?:\.\w+)?)=([\w.-]+):[^\s:]+\s*$/gm)) if (m[1] !== vendor) out.add(`${m[1]}:${arch}`);
  return [...out];
}
/** Packages from the time before C++11 name no language version. With the core of another package, which has moved on since, their boards need one.
 *  Older still are those that put the packed core where the engine no longer looks for it, or do not say where the preprocessed file goes. Boards with
 *  the core of Arduino are built with the compiler of that core, not with the one of the day the package was made. */
export function upToDate(dataDir: string, fqbn: string): string[] {
  const [vendor, arch, board] = fqbn.split(':'), home = path.join(dataDir, 'packages', vendor, 'hardware', arch); if (!plain(vendor, arch, board ?? '') || !fs.existsSync(home)) return [];
  const read = (n: string) => fs.readdirSync(home).filter((v) => !v.startsWith('.')).map((v) => path.join(home, v, n)).filter((f) => fs.existsSync(f)).map((f) => fs.readFileSync(f, 'utf8')).join('\n');
  const text = read('platform.txt'), flags = /^compiler\.cpp\.flags=(.*\S)\s*$/m.exec(text)?.[1], core = read('boards.txt').split(/\r?\n/).some((l) => l.startsWith(board + '.') && /build\.core=[\w.-]+:/.test(l));
  const macros = /^recipe\.preproc\.macros=(.*\S)\s*$/m.exec(text)?.[1], gcc = arch === 'avr' && vendor !== 'arduino' && /runtime\.tools\.avr-gcc\.path/.test(/^compiler\.path=.*$/m.exec(text)?.[0] ?? 'runtime.tools.avr-gcc.path') && (core || toolless(dataDir, `${vendor}:${arch}`)) ? newest(dataDir) : '';
  const pack = /^recipe\.ar\.pattern=(.*\{build\.path\}[\\/]\{archive_file\}.*\S)\s*$/m.exec(text)?.[1];
  return [...(flags && core && !/-std=/.test(flags) ? [`compiler.cpp.flags=${flags} -std=gnu++11`] : []), ...(pack ? [`recipe.ar.pattern=${pack.replace(/\{build\.path\}[\\/]\{archive_file\}/, '{archive_file_path}')}`] : []), ...(macros && !macros.includes('{preprocessed_file_path}') ? [`recipe.preproc.macros=${macros} -o "{preprocessed_file_path}"`] : []), ...(gcc ? [`compiler.path={runtime.tools.avr-gcc-${gcc}.path}/bin/`] : [])];
}
type Needing = Release & { toolsDependencies?: { packager: string; name: string; version: string }[] };
/** An AVR package that names no compiler; the old Arduino IDE had one of its own. */
export const toolless = (dataDir: string, id: string) => { const [vendor, arch] = id.split(':'), r = arch === 'avr' ? release(dataDir, vendor, arch, '') as Needing | undefined : undefined; return !!r && !(r.toolsDependencies ?? []).some((t) => t.name === 'avr-gcc'); };
/** The compiler that the installed AVR core of Arduino asks for. */
function newest(dataDir: string): string {
  const home = path.join(dataDir, 'packages', 'arduino', 'hardware', 'avr'), have = fs.existsSync(home) ? fs.readdirSync(home).filter((x) => !x.startsWith('.'))[0] : undefined;
  const v = have ? (release(dataDir, 'arduino', 'avr', have) as Needing | undefined)?.toolsDependencies?.find((t) => t.name === 'avr-gcc')?.version : undefined;
  return v && plain(v) && fs.existsSync(path.join(dataDir, 'packages', 'arduino', 'tools', 'avr-gcc', v)) ? v : '';
}
/** Mends the files of an installed package: known faults (resources/repairs.json), and what the engine refuses: board names with other signs than letters, digits, "-" and "_", and board menus without a title. */
export function mendFiles(home: string, patch: Repair['patch'] = []): void {
  for (const [name, from, to] of patch) { const f = path.join(home, name); if (!fs.existsSync(f)) continue; const s = fs.readFileSync(f, 'utf8'); if (s.includes(from) && !s.includes(to)) fs.writeFileSync(f, s.split(from).join(to)); }
  const f = path.join(home, 'boards.txt'), local = path.join(home, 'boards.local.txt'); if (!fs.existsSync(f)) return;
  let s = fs.readFileSync(f, 'utf8'); const odd = [...s.matchAll(/^([^\s#=.]*[^\s#=.\w-][^\s#=.]*)\.name=/gm)].map((m) => m[1]);
  if (odd.length) { s = s.split('\n').map((l) => { const o = odd.find((x) => l.startsWith(x + '.')); return o ? o.replace(/[^\w-]/g, '_') + l.slice(o.length) : l; }).join('\n'); fs.writeFileSync(f, s); }
  if (fs.existsSync(local)) return; const named = new Set([...s.matchAll(/^menu\.([\w-]+)=/gm)].map((m) => m[1])), bare = new Set([...s.matchAll(/^[\w-]+\.menu\.([\w-]+)\./gm)].map((m) => m[1]).filter((x) => !named.has(x)));
  if (bare.size) fs.writeFileSync(local, [...bare].map((x) => `menu.${x}=${x[0].toUpperCase()}${x.slice(1)}\n`).join(''));
}
/** Makers whose tools a package uses although its own list does not hold them. */
export function strangers(dataDir: string, id: string): string[] {
  const [vendor, arch] = id.split(':'), r = release(dataDir, vendor, arch, '') as (Release & { toolsDependencies?: { packager: string }[] }) | undefined;
  return [...new Set((r?.toolsDependencies ?? []).map((t) => t.packager).filter((x) => x !== vendor && x !== 'arduino' && x !== 'builtin'))];
}

type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;
// Names that Windows does not know, such as the icon files of a Mac, stop the engine, too.
// Of some archives the engine unpacks nothing at all and then misses the folder; the tar of the system reads them.
export const LOOSE = /no unique root dir in archive|reading package root dir: open |extracting archive: Create file [^]*syntax is incorrect/i;
interface Release { architecture: string; version: string; url: string; archiveFileName: string; checksum: string; size: string }

/** The entry of a package in the lists on disk. */
export function release(dataDir: string, vendor: string, arch: string, version: string): Release | undefined {
  const found: Release[] = [];
  for (const f of fs.readdirSync(dataDir).filter((x) => /^package_[\w.-]*index\.json$/.test(x))) {
    try { for (const p of JSON.parse(fs.readFileSync(path.join(dataDir, f), 'utf8').replace(/^\ufeff/, '')).packages ?? []) if (p.name === vendor) for (const r of p.platforms ?? []) if (r.architecture === arch && (!version || r.version === version)) found.push(r); } catch { /* Not a list. */ }
  }
  return found.sort((a, b) => b.version.localeCompare(a.version, 'en', { numeric: true }))[0];
}
/** Checks an archive against its list and unpacks it to `to`. What was there goes only when the new files are complete. */
async function place(dataDir: string, r: { url: string; archiveFileName: string; checksum: string; size: string }, to: string, get: Get, good: (dir: string) => boolean): Promise<void> {
  const sum = /^SHA-256:([0-9a-f]{64})$/i.exec(r.checksum ?? '')?.[1].toLowerCase(); if (!sum) throw new Error('PACKAGE_LOOSE');
  // The checksum says whether it is the right file; some lists give a wrong size.
  const same = (d: Buffer) => crypto.createHash('sha256').update(d).digest('hex') === sum, kept = path.join(dataDir, 'staging', 'packages', path.basename(r.archiveFileName));
  let data = fs.existsSync(kept) ? fs.readFileSync(kept) : Buffer.alloc(0);
  if (!same(data)) { const a = await get(r.url, { signal: AbortSignal.timeout(1200000) }).catch(() => undefined); if (!a?.ok) throw new Error('PACKAGE_LOOSE'); data = Buffer.from(await a.arrayBuffer()); if (!same(data)) throw new Error('PACKAGE_LOOSE'); }
  const home = path.dirname(to), tmp = path.join(home, `.${path.basename(to)}.part`), pack = path.join(home, `.${path.basename(to)}.archive`);
  fs.rmSync(tmp, { recursive: true, force: true }); fs.mkdirSync(tmp, { recursive: true });
  try {
    fs.writeFileSync(pack, data);
    // The tar of Windows reads zip archives, too, and refuses names that lead out of the folder.
    const tar = process.platform === 'win32' ? path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32', 'tar.exe') : 'tar';
    await new Promise<void>((ok, fail) => execFile(tar, ['--exclude', '._*', '--exclude', 'Icon?', '-xf', pack, '-C', tmp], { windowsHide: true }, (e) => (e ? fail(new Error('PACKAGE_LOOSE')) : ok())));
    // Archives with one folder of their own come here only for the names inside.
    const inside = fs.readdirSync(tmp), top = inside.length === 1 && fs.statSync(path.join(tmp, inside[0])).isDirectory() ? path.join(tmp, inside[0]) : tmp;
    if (!inside.length || !good(top)) throw new Error('PACKAGE_LOOSE');
    // One version at a time, as the engine does it.
    fs.rmSync(to, { recursive: true, force: true }); fs.renameSync(top, to);
  } finally { fs.rmSync(pack, { force: true }); fs.rmSync(tmp, { recursive: true, force: true }); }
}
const plain = (...x: string[]) => x.every((y) => /^[\w.+-]+$/.test(y) && !/^\.+$/.test(y));
export async function installLoose(dataDir: string, vendor: string, arch: string, version: string, get: Get): Promise<string> {
  const r = release(dataDir, vendor, arch, version); if (!r || !plain(vendor, arch, r.version)) throw new Error('PACKAGE_LOOSE');
  const home = path.join(dataDir, 'packages', vendor, 'hardware', arch), to = path.join(home, r.version);
  await place(dataDir, r, to, get, (top) => fs.existsSync(path.join(top, 'boards.txt')) && (fs.existsSync(path.join(top, 'platform.txt')) || borrowed(fs.readFileSync(path.join(top, 'boards.txt'), 'utf8'), `${vendor}:${arch}`).length > 0));
  for (const old of fs.readdirSync(home)) if (old !== r.version && !old.startsWith('.')) fs.rmSync(path.join(home, old), { recursive: true, force: true });
  return r.version;
}
/** The tool the engine could not unpack, named in its message. */
export const looseTool = (message: string) => /Cannot install tool ([\w.+-]+):([\w.+-]+)@([\w.+-]+): [^]*(?:no unique root dir|reading package root dir: open |syntax is incorrect)/i.exec(message)?.slice(1, 4) as [string, string, string] | undefined;
const HOST: Record<string, RegExp> = { win32: /mingw|cygwin/i, darwin: /apple|darwin/i, linux: /x86_64.*linux|amd64.*linux/i };
/** A compiler or loader program with a loose archive. The engine finds it in its place at the next try. */
export async function installLooseTool(dataDir: string, [vendor, name, version]: [string, string, string], get: Get): Promise<void> {
  if (!plain(vendor, name, version)) throw new Error('PACKAGE_LOOSE'); type Sys = { host: string; url: string; archiveFileName: string; checksum: string; size: string }; const hits: Sys[] = [];
  for (const f of fs.readdirSync(dataDir).filter((x) => /^package_[\w.-]*index\.json$/.test(x))) {
    try { for (const p of JSON.parse(fs.readFileSync(path.join(dataDir, f), 'utf8').replace(/^\ufeff/, '')).packages ?? []) if (p.name === vendor) for (const t of p.tools ?? []) if (t.name === name && t.version === version) hits.push(...(t.systems as Sys[]).filter((s) => HOST[process.platform]?.test(s.host))); } catch { /* Not a list. */ }
  }
  if (!hits.length) throw new Error('PACKAGE_LOOSE');
  await place(dataDir, hits[0], path.join(dataDir, 'packages', vendor, 'tools', name, version), get, () => true);
}
