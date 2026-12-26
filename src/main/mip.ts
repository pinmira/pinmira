// Packages of the official MicroPython index (micropython.org/pi), stored in the "lib" folder of the project:
// from there they go to the board with the project, and the simulated Pico has them, too.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

export interface PyPackage { name: string; version: string; description: string }
type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;
const ROOT = 'https://micropython.org/pi/v2', LIMIT = 2 << 20;
const load = async (get: Get, url: string): Promise<Buffer> => { const r = await get(url, { signal: AbortSignal.timeout(30000) }).catch(() => undefined); if (!r?.ok) throw new Error('PACKAGE_NET'); const d = Buffer.from(await r.arrayBuffer()); if (d.length > LIMIT) throw new Error('PACKAGE_BAD'); return d; };
const json = (d: Buffer): Record<string, unknown> => { try { return JSON.parse(d.toString('utf8')) as Record<string, unknown>; } catch { throw new Error('PACKAGE_BAD'); } };

export async function packages(get: Get): Promise<PyPackage[]> {
  const all = (json(await load(get, `${ROOT}/index.json`)).packages ?? []) as { name?: unknown; version?: unknown; description?: unknown; path?: unknown; versions?: Record<string, unknown> }[];
  // Packages for the PC version of MicroPython are of no use on a board.
  return all.filter((p) => typeof p.name === 'string' && p.versions?.py && !/^unix-ffi\//.test(String(p.path ?? ''))).map((p) => ({ name: String(p.name), version: String(p.version ?? ''), description: String(p.description ?? '') })).sort((a, b) => a.name.localeCompare(b.name));
}
/** Brings a package and what it needs. Everything is loaded and checked before the first file is written. */
export async function addPackage(get: Get, dir: string, name: string): Promise<{ version: string; files: string[] }> {
  const files = new Map<string, Buffer>(), seen = new Set<string>(); let version = '';
  const take = async (n: string, v: string) => {
    if (seen.has(n) || seen.size > 40) return; seen.add(n);
    if (!/^[\w.-]+$/.test(n) || !/^[\w.-]+$/.test(v)) throw new Error('PACKAGE_BAD');
    const p = json(await load(get, `${ROOT}/package/py/${n}/${v}.json`)); if (n === name) version = String(p.version ?? '');
    for (const [file, hash] of (p.hashes ?? []) as [string, string][]) {
      if (!/^[0-9a-f]{8,64}$/.test(hash) || !/^[\w./-]+$/.test(file) || file.split('/').some((x) => !x || x === '..' || x === '.')) throw new Error('PACKAGE_BAD');
      const d = await load(get, `${ROOT}/file/${hash.slice(0, 2)}/${hash}`); if (!crypto.createHash('sha256').update(d).digest('hex').startsWith(hash)) throw new Error('PACKAGE_BAD');
      files.set(file, d);
    }
    // This one builds on another and does not say so in the index.
    if (n === 'umqtt.robust') await take('umqtt.simple', 'latest');
    for (const [d, w] of (p.deps ?? []) as [string, string][]) await take(String(d), String(w || 'latest'));
  };
  await take(name, 'latest'); if (!files.size) throw new Error('PACKAGE_BAD');
  for (const [f, d] of files) { const to = path.join(dir, 'lib', ...f.split('/')); fs.mkdirSync(path.dirname(to), { recursive: true }); fs.writeFileSync(to, d); }
  return { version, files: [...files.keys()].map((f) => 'lib/' + f) };
}
