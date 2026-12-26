// Looks for a newer release on GitHub. It is downloaded only when the user asks for it, and only
// started when its checksum is the one published with the release.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
// Without a "repository" in package.json the check is off.
export function newer(a: string, b: string): boolean {
  const n = (v: string) => v.replace(/^v/, '').split(/[-+]/)[0].split('.').map(Number), x = n(a), y = n(b);
  for (let i = 0; i < 3; i++) if ((x[i] || 0) !== (y[i] || 0)) return (x[i] || 0) > (y[i] || 0);
  return /-/.test(b) && !/-/.test(a);
}
export const repoOf = (url: string | undefined) => /github\.com[/:]([\w.-]+\/[\w.-]+?)(?:\.git)?\/?$/.exec(url ?? '')?.[1];
export async function findUpdate(repo: string | undefined, version: string, get: (url: string, init: { signal: AbortSignal }) => Promise<{ ok: boolean; json(): Promise<unknown> }>): Promise<{ version: string; url: string } | null> {
  if (!repo) return null;
  const r = await get(`https://api.github.com/repos/${repo}/releases/latest`, { signal: AbortSignal.timeout(15000) });
  if (!r.ok) throw new Error('UPDATE_FAILED');
  const tag = String((await r.json() as { tag_name?: unknown }).tag_name ?? '');
  return /^v?\d+\.\d+/.test(tag) && newer(tag, version) ? { version: tag.replace(/^v/, ''), url: `https://github.com/${repo}/releases/tag/${encodeURIComponent(tag)}` } : null;
}

type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;
export async function fetchInstaller(repo: string, version: string, dir: string, get: Get, progress: (percent: number) => void): Promise<string> {
  const name = `Pinmira-Setup-${version}-x64.exe`, base = `https://github.com/${repo}/releases/download/v${version}/`;
  const load = async (f: string, ms: number) => { const r = await get(base + f, { signal: AbortSignal.timeout(ms) }); if (!r.ok) throw new Error('UPDATE_FAILED'); return r; };
  const want = (await (await load('SHA256SUMS.txt', 30000)).text()).split(/\r?\n/).map((l) => /^([0-9a-f]{64}) [ *](.+)$/i.exec(l)).find((m) => m?.[2] === name)?.[1].toLowerCase();
  if (!want) throw new Error('UPDATE_FAILED');
  const r = await load(name, 30 * 60000), total = Number(r.headers.get('content-length')) || 0, folder = fs.mkdtempSync(path.join(dir, 'pinmira-')), file = path.join(folder, name), hash = crypto.createHash('sha256');
  try {
    const out = fs.openSync(file, 'w'); let have = 0, shown = -1;
    try { for await (const part of r.body as unknown as AsyncIterable<Uint8Array>) { fs.writeSync(out, part); hash.update(part); have += part.length; const p = total ? Math.floor((have / total) * 99) : 0; if (p !== shown) progress((shown = p)); } } finally { fs.closeSync(out); progress(100); }
    if (hash.digest('hex') !== want) throw new Error('UPDATE_BROKEN');
    return file;
  } catch (e) { fs.rmSync(folder, { recursive: true, force: true }); throw e; } // Nothing half loaded stays behind.
}
