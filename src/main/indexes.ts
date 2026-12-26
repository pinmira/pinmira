// Package lists of board makers. The engine downloads them one after another and repeats all of
// them at every start while a single one is missing, so one blocked address can delay the
// start by minutes. The app downloads them itself, in parallel, and gives the engine only
// the lists that are on disk. A list also holds the checksums of the programs that get installed, so
// plain http, which anybody on the way can change, is not accepted.
import fs from 'node:fs';
import path from 'node:path';

export type Fetch = (url: string, init: { signal: AbortSignal }) => Promise<{ ok: boolean; status: number; text(): Promise<string> }>;
export function indexFile(dir: string, url: string): string | undefined {
  try { const u = new URL(url), n = path.posix.basename(u.pathname); return u.protocol === 'https:' && /^[\w.-]+\.json$/.test(n) ? path.join(dir, n) : undefined; } catch { return undefined; }
}
/** Addresses the engine can load without downloading; ones the app cannot handle are passed on. */
export function onDisk(dir: string, urls: string[]): string[] {
  return urls.filter((u) => { const f = indexFile(dir, u); return f ? fs.existsSync(f) : /^(https|file):/.test(u); });
}
/** Small faults for which the engine refuses a whole list: one entry where a row of them belongs, files without a checksum that is known otherwise, and makers whose name holds a space. */
export function mendList(text: string, sums: Record<string, [string, number]> = {}): string {
  const all = JSON.parse(text) as { packages?: unknown }; if (!Array.isArray(all.packages)) throw new Error('Not a package list');
  type Row = { url?: string; checksum?: string; size?: string; systems?: Row[] }; let changed = false;
  const fill = (x: Row) => { const k = x.url && !x.checksum && Object.hasOwn(sums, x.url) ? sums[x.url] : undefined; if (k) { x.checksum = 'SHA-256:' + k[0]; x.size = String(k[1]); changed = true; } };
  const plain = (x: { [k: string]: unknown } | undefined, k: string) => { const v = x?.[k]; if (typeof v === 'string' && /[^\w.-]/.test(v)) { x![k] = v.replace(/[^\w.-]+/g, '_'); changed = true; } };
  for (const p of all.packages as Record<string, unknown>[]) { plain(p, 'name'); for (const r of [p?.platforms].flat() as Record<string, unknown>[]) for (const d of [r?.toolsDependencies].flat() as Record<string, unknown>[]) plain(d, 'packager'); }
  for (const p of all.packages as Record<string, Row[] | Row | undefined>[]) for (const n of ['platforms', 'tools']) { let v = p?.[n]; if (v && typeof v === 'object' && !Array.isArray(v)) { v = p[n] = [v]; changed = true; } for (const r of (v ?? []) as (Row & Record<string, unknown>)[]) { for (const k of ['boards', 'toolsDependencies', 'systems']) { const w = r?.[k]; if (w && typeof w === 'object' && !Array.isArray(w)) { r[k] = [w]; changed = true; } } fill(r); for (const s of Array.isArray(r.systems) ? r.systems : []) fill(s); } }
  return changed ? JSON.stringify(all) : text;
}
/** Downloads lists in parallel. A broken or unreachable list never replaces a good file. */
export async function download(dir: string, urls: string[], get: Fetch, ms = 30000, sums: Record<string, [string, number]> = {}): Promise<{ saved: string[]; failed: string[] }> {
  const saved: string[] = [], failed: string[] = [];
  fs.mkdirSync(dir, { recursive: true });
  await Promise.all(urls.map(async (url) => {
    const f = indexFile(dir, url);
    if (!f) return;
    try {
      const r = await get(url, { signal: AbortSignal.timeout(ms) });
      if (!r.ok) throw new Error('HTTP ' + r.status);
      const text = mendList(await r.text(), sums);
      fs.writeFileSync(f + '.part', text);
      fs.renameSync(f + '.part', f);
      saved.push(url);
    } catch { failed.push(url); }
  }));
  return { saved, failed };
}
