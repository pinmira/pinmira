// Keeps a project the same in two places. The place is behind the small Provider interface: today it is
// a folder (OneDrive, Google Drive, Dropbox, a network share, a USB stick); a server of our own only has
// to offer the same four calls. See docs/bulut_altyapisi.md.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { swapIn } from './files';

export interface Provider {
  /** Path with "/" -> SHA-256 of every file of the project. */
  list(project: string): Promise<Map<string, string>>;
  read(project: string, file: string): Promise<Buffer>;
  write(project: string, file: string, data: Buffer): Promise<void>;
  remove(project: string, file: string): Promise<void>;
}
export type Change = 'send' | 'receive' | 'removeThere' | 'removeHere' | 'conflict';
export interface SyncFile { path: string; change: Change }

const sha = (d: Buffer) => crypto.createHash('sha256').update(d).digest('hex'), SKIP = /(^|\/)(\.git|build|node_modules)(\/|$)|\.pinmira-(tmp|part)$/i, LIMIT = 20 * 1024 * 1024;
export function localFiles(dir: string): Map<string, string> {
  const out = new Map<string, string>();
  if (fs.existsSync(dir)) for (const f of fs.readdirSync(dir, { recursive: true, encoding: 'utf8' })) {
    const name = f.replace(/\\/g, '/'), s = SKIP.test(name) ? undefined : fs.lstatSync(path.join(dir, f));
    if (s?.isFile() && s.size <= LIMIT) out.set(name, sha(fs.readFileSync(path.join(dir, f))));
  }
  return out;
}
/** What to do with each file, from both sides and their state at the last sync. */
export function plan(here: Map<string, string>, there: Map<string, string>, base: Record<string, string>): SyncFile[] {
  const out: SyncFile[] = [];
  for (const p of new Set([...here.keys(), ...there.keys()])) {
    const a = here.get(p), b = there.get(p), o = base[p];
    if (a === b) continue;
    out.push({ path: p, change: a === o ? (b === undefined ? 'removeHere' : 'receive') : b === o ? (a === undefined ? 'removeThere' : 'send') : 'conflict' });
  }
  return out.sort((x, y) => x.path.localeCompare(y.path));
}

export class FolderProvider implements Provider {
  constructor(private root: string) {}
  private file(project: string, f: string) {
    const base = path.join(this.root, project), full = path.resolve(base, f), rel = path.relative(base, full);
    if (!rel || rel.startsWith('..') || path.isAbsolute(rel)) throw new Error('SYNC_PATH');
    return full;
  }
  private check() { if (!fs.existsSync(this.root)) throw new Error('SYNC_PLACE'); } // An unplugged drive is not an empty project.
  async list(project: string) { this.check(); return localFiles(path.join(this.root, project)); }
  async read(project: string, f: string) { return fs.readFileSync(this.file(project, f)); }
  async write(project: string, f: string, data: Buffer) { this.check(); put(this.file(project, f), data); }
  async remove(project: string, f: string) { this.check(); fs.rmSync(this.file(project, f), { force: true }); }
}
/** A file is complete or not there at all, also when the cable is pulled. So one that stays blocked is an error and keeps its old content. */
function put(file: string, data: Buffer) { fs.mkdirSync(path.dirname(file), { recursive: true }); swapIn(file, data, { tmp: file + '.pinmira-part', direct: false }); }

export class Sync {
  constructor(private provider: Provider, private store: string) {}
  private stateFile(dir: string) { return path.join(this.store, sha(Buffer.from(path.resolve(dir).toLowerCase())).slice(0, 20) + '.json'); }
  private base(dir: string): Record<string, string> { try { return JSON.parse(fs.readFileSync(this.stateFile(dir), 'utf8')); } catch { return {}; } }
  async preview(dir: string): Promise<SyncFile[]> { return plan(localFiles(dir), await this.provider.list(path.basename(dir)), this.base(dir)); }
  /** Carries out the plan. For files changed on both sides `choose` says which one stays; without an answer both are left alone. */
  async run(dir: string, choose: Record<string, 'mine' | 'theirs'>, trash: (file: string) => Promise<void>): Promise<{ done: number; left: string[] }> {
    const name = path.basename(dir), here = localFiles(dir), there = await this.provider.list(name), base = this.base(dir), left: string[] = [];
    let done = 0;
    for (const { path: p, change } of plan(here, there, base)) {
      const mine = choose[p] === 'mine', what: Change = change !== 'conflict' ? change : !choose[p] ? 'conflict' : mine ? (here.has(p) ? 'send' : 'removeThere') : there.has(p) ? 'receive' : 'removeHere', file = path.join(dir, p);
      if (what === 'conflict') { left.push(p); continue; }
      // The other side may have changed since the list was made; then the file waits for the next run.
      if (what === 'send') { const d = fs.readFileSync(file); await this.provider.write(name, p, d); base[p] = sha(d); }
      else if (what === 'receive') { const d = await this.provider.read(name, p); if (sha(d) !== there.get(p) || (fs.existsSync(file) ? sha(fs.readFileSync(file)) : undefined) !== here.get(p)) { left.push(p); continue; } put(file, d); base[p] = sha(d); }
      else if (what === 'removeThere') { await this.provider.remove(name, p); delete base[p]; }
      else { await trash(file); delete base[p]; }
      done++; this.save(dir, base);
    }
    for (const [p, h] of localFiles(dir)) if (there.get(p) === h) base[p] = h; // Files that were the same from the start.
    this.save(dir, base);
    return { done, left };
  }
  private save(dir: string, base: Record<string, string>) { fs.mkdirSync(this.store, { recursive: true }); const f = this.stateFile(dir); swapIn(f, JSON.stringify(base), { tmp: f + '.tmp', direct: true }); }
}
