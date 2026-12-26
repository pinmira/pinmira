// Downloads the two programs the app starts, arduino-cli and clangd, into resources/bin.
// Versions and SHA-256 values are fixed here; a file that does not match is not used.
// Usage: node scripts/fetch-tools.mjs [--platform win32-x64]
import { execFileSync } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { tools } from './tools.mjs';

const arg = process.argv.indexOf('--platform'), target = arg > 0 ? process.argv[arg + 1] : `${process.platform}-${process.arch}`;
const root = path.resolve(import.meta.dirname, '..'), bin = path.join(root, 'resources', 'bin'), cache = path.join(root, '.cache');
const sha = (f) => { const h = crypto.createHash('sha256'), b = Buffer.alloc(1 << 20), d = fs.openSync(f, 'r'); for (let n; (n = fs.readSync(d, b)) > 0;) h.update(b.subarray(0, n)); fs.closeSync(d); return h.digest('hex'); };

/** Continues a partial file, so a slow or broken connection does not start over. */
async function download(url, file, sum) {
  if (fs.existsSync(file) && sha(file) === sum) return;
  const part = file + '.part';
  for (let attempt = 1; ; attempt++) {
    try {
      const have = fs.existsSync(part) ? fs.statSync(part).size : 0;
      const r = await fetch(url, { headers: have ? { Range: `bytes=${have}-` } : {} });
      if (r.status !== 416) {
        if (!r.ok) throw new Error('HTTP ' + r.status);
        const out = fs.openSync(part, r.status === 206 ? 'a' : 'w'), total = Number(r.headers.get('content-length')) + (r.status === 206 ? have : 0);
        let done = r.status === 206 ? have : 0, shown = Date.now();
        const reader = r.body.getReader();
        try {
          for (;;) {
            let t; const { value, done: end } = await Promise.race([reader.read(), new Promise((_ok, fail) => { t = setTimeout(() => fail(new Error('no data for 30 s')), 30000); })]).finally(() => clearTimeout(t));
            if (end) break;
            fs.writeSync(out, value); done += value.length;
            if (Date.now() - shown > 10000) { shown = Date.now(); console.log(`  ${(done / 1e6).toFixed(1)} / ${(total / 1e6).toFixed(1)} MB`); }
          }
        } finally { fs.closeSync(out); void reader.cancel().catch(() => {}); }
      }
      if (sha(part) !== sum) { fs.rmSync(part); throw new Error('checksum does not match'); }
      fs.renameSync(part, file);
      return;
    } catch (e) { if (attempt >= 20) throw e; console.log(`  ${e.message}, trying again (${attempt})`); await new Promise((ok) => setTimeout(ok, 2000)); }
  }
}
function unpack(file, dir) {
  fs.rmSync(dir, { recursive: true, force: true }); fs.mkdirSync(dir, { recursive: true });
  // Windows ships a tar that also reads zip files; Git Bash would find a different one first.
  if (process.platform === 'win32') execFileSync(path.join(process.env.SystemRoot, 'System32', 'tar.exe'), ['-xf', file, '-C', dir]);
  else if (file.endsWith('.zip') && process.platform === 'linux') execFileSync('unzip', ['-q', file, '-d', dir]);
  else execFileSync('tar', ['-xf', file, '-C', dir]);
}

fs.mkdirSync(cache, { recursive: true }); fs.mkdirSync(bin, { recursive: true });
for (const [name, tool] of Object.entries(tools)) {
  const x = tool.files[target], done = path.join(bin, `.${name}-${tool.version}-${target}`);
  if (!x) { console.log(`${name}: no build for ${target}${tool.optional ? ', skipped' : ''}`); if (tool.optional) continue; process.exit(1); }
  if (fs.existsSync(done)) { console.log(`${name} ${tool.version}: ready`); continue; }
  console.log(`${name} ${tool.version}: ${x.url}`);
  const file = path.join(cache, path.basename(new URL(x.url).pathname)), tmp = path.join(cache, name);
  await download(x.url, file, x.sha256);
  unpack(file, tmp);
  for (const f of fs.readdirSync(bin)) if (f.startsWith(`.${name}-`)) fs.rmSync(path.join(bin, f));
  tool.install(tmp, bin, target);
  fs.rmSync(tmp, { recursive: true, force: true });
  fs.writeFileSync(done, '');
  console.log(`${name} ${tool.version}: installed`);
}
