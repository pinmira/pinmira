// Some makers have taken files of their packages off the net. The same file often lies at another address, for
// example at the maker of the compiler. The list in resources/repairs.json names it by the checksum the package
// list asks for, so only exactly the same file is taken; the engine checks it once more.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;
interface System { host?: string; url?: string; archiveFileName?: string; checksum?: string }
/** A large download that broke off. The engine goes on where it stopped when it is asked again. */
export const BROKEN = /unexpected EOF|connection (?:was )?(?:reset|forcibly closed|aborted)|forcibly closed by the remote host|i\/o timeout|stream error/i;
export const GONE = /download failed|failed to verify certificate/i;
/** Puts the files of this package that have another address into the download folder; returns how many. */
export async function fromMirrors(dataDir: string, id: string, mirrors: Record<string, string>, get: Get): Promise<number> {
  const [vendor, arch] = id.split(':'), want: System[] = []; let n = 0;
  for (const f of fs.readdirSync(dataDir).filter((x) => /^package_[\w.-]*index\.json$/.test(x))) {
    try {
      const all = (JSON.parse(fs.readFileSync(path.join(dataDir, f), 'utf8').replace(/^\ufeff/, '')).packages ?? []) as { name: string; platforms?: (System & { architecture: string; toolsDependencies?: { packager: string; name: string; version: string }[] })[]; tools?: { name: string; version: string; systems?: System[] }[] }[];
      const mine = all.filter((p) => p.name === vendor).flatMap((p) => p.platforms ?? []).filter((r) => r.architecture === arch), tools = new Set(mine.flatMap((r) => r.toolsDependencies ?? []).map((t) => `${t.packager}|${t.name}|${t.version}`));
      want.push(...mine, ...all.flatMap((p) => (p.tools ?? []).filter((t) => tools.has(`${p.name}|${t.name}|${t.version}`)).flatMap((t) => t.systems ?? [])));
    } catch { /* Not a list. */ }
  }
  const to = path.join(dataDir, 'staging', 'packages'), done = new Set<string>();
  for (const s of want) {
    const sum = /^SHA-256:([0-9a-f]{64})$/i.exec(s.checksum ?? '')?.[1].toLowerCase(), url = sum && Object.hasOwn(mirrors, sum) ? mirrors[sum] : undefined, name = path.basename(s.archiveFileName ?? ''); if (!sum || !url || !name || done.has(sum)) continue;
    done.add(sum); const r = await get(url, { signal: AbortSignal.timeout(1200000) }).catch(() => undefined); if (!r?.ok) continue;
    const d = Buffer.from(await r.arrayBuffer()); if (crypto.createHash('sha256').update(d).digest('hex') !== sum) continue;
    fs.mkdirSync(to, { recursive: true }); fs.writeFileSync(path.join(to, name), d); n++;
  }
  return n;
}
