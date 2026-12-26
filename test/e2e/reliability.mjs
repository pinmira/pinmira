// Tries to break the built app: a harmful project, killed helper programs, files changed behind its
// back, a second start, and minutes of serial data at full speed. Windows only.
// Usage: PINMIRA_E2E=<folder> [MINUTES=3] node reliability.mjs <screenshot dir>
import { _electron } from 'playwright-core';
import { execFileSync, spawn } from 'node:child_process';
import fs from 'node:fs';
import { createRequire } from 'node:module';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), shots = process.argv[2], root = process.env.PINMIRA_E2E, minutes = Number(process.env.MINUTES ?? 3);
if (!root || !shots) { console.error('Set PINMIRA_E2E and give a screenshot folder.'); process.exit(2); }
fs.mkdirSync(shots, { recursive: true });
const work = path.join(root, 'work', 'e2e4'); fs.rmSync(work, { recursive: true, force: true });
const make = (name, ino, more = {}) => { const d = path.join(work, name); fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(path.join(d, name + '.ino'), ino); for (const [f, t] of Object.entries(more)) fs.writeFileSync(path.join(d, f), t); return d; };
const empty = 'void setup() {}\nvoid loop() {}\n', proof = path.join(work, 'proof.txt'), helper = path.join(work, 'helper.bat');
const good = make('Iyi', empty), other = make('Diger', empty), bad = make('Kotu', empty, { 'sketch.yaml': `build_flags: -wrapper ${helper.replace(/\\/g, '/')}\n` });
fs.writeFileSync(helper, `@echo ran > "${proof}"\r\n@%*\r\n`);
const old = Buffer.from([0x2f, 0x2f, 0x20, 0x73, 0xfd, 0x63, 0x61, 0x6b, 0x6c, 0xfd, 0x6b, 0x0d, 0x0a]); fs.writeFileSync(path.join(good, 'eski.h'), old);
const loud = make('Hizli', 'unsigned long n = 0;\nvoid setup() { Serial.begin(2000000); }\nvoid loop() { Serial.println(n++); }\n');
const profile = path.join(work, 'profile'); fs.mkdirSync(profile);
const boards = Object.fromEntries([good, bad, other, loud].map((d) => [d, { fqbn: 'arduino:avr:uno', port: '', programmer: '' }]));
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [good, bad, loud], boards }));
const env = { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(work, 'projects') };
const app = await _electron.launch({ args: [appDir], env }), w = await app.firstWindow(), pid = await app.evaluate(() => process.pid); let failed = 0;
const errors = []; w.on('pageerror', (e) => errors.push(e.message));
const step = async (name, f) => { const t = Date.now(); try { const r = await f(); console.log('OK  ', name, `${Date.now() - t}ms`, r ?? ''); } catch (e) { failed++; console.log('FAIL', name, e.message.split('\n').slice(0, 5).join(' | ')); } await w.screenshot({ path: path.join(shots, name + '.png') }).catch(() => {}); };
const box = (n) => app.evaluate(({ dialog }, response) => { globalThis.asked = []; dialog.showMessageBox = async (_w, o) => { globalThis.asked.push(o.detail); return { response }; }; }, n);
const pick = (dir) => app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, dir).then(() => w.locator('.project').click()).then(() => w.locator('.tab.on', { hasText: path.basename(dir) + '.ino' }).waitFor({ timeout: 15000 }));
const build = async () => { await w.locator('.btabs button', { hasText: 'Çıktı' }).click(); await w.locator('.step').nth(1).click(); await w.waitForTimeout(400); await w.waitForFunction(() => /Derleme (tamam|başarısız)/.test(document.querySelector('.out')?.innerText ?? ''), undefined, { timeout: 90000 }); return (await w.locator('.out').innerText()).trim().split('\n').at(-1); };
const kids = (name) => { try { return execFileSync('powershell', ['-NoProfile', '-Command', `(Get-CimInstance Win32_Process -Filter "Name='${name}'" | Where-Object { $_.ExecutablePath -like '${appDir}*' -and $_.ParentProcessId -eq ${pid} }).ProcessId`], { encoding: 'utf8' }).trim().split(/\s+/).filter(Boolean).map(Number); } catch { return []; } };
const codeReady = () => w.locator('footer .dot.ok', { hasText: 'Kod denetimi' }).waitFor({ timeout: 60000 });

await w.getByText('Motor hazır').waitFor({ timeout: 300000 });
await step('r1-untrusted', async () => {
  await box(0); await w.locator('.recent', { hasText: 'Kotu' }).click(); await w.locator('.tab.on').waitFor(); await w.waitForTimeout(4000);
  await w.locator('.step').nth(1).click(); await w.waitForTimeout(3000);
  const asked = await app.evaluate(() => globalThis.asked);
  if (!asked.length || !asked[0].includes('-wrapper')) throw new Error('nobody was asked: ' + asked);
  if (fs.existsSync(proof)) throw new Error('the helper program ran without permission');
  return `asked ${asked.length} times, nothing ran`;
});
await step('r2-trusted', async () => { await box(1); const r = await build(); if (!fs.existsSync(proof)) throw new Error('flags were not used'); return `${r}; flag used only after agreeing`; });
await step('r3-changed-risk', async () => { fs.rmSync(proof); fs.appendFileSync(path.join(bad, 'sketch.yaml'), '# x\n'); await box(0); fs.writeFileSync(path.join(bad, 'sketch.yaml'), fs.readFileSync(path.join(bad, 'sketch.yaml'), 'utf8').replace('helper.bat', 'helper.bat -B.')); await w.waitForTimeout(2500); fs.rmSync(proof, { force: true }); await w.locator('.step').nth(1).click(); await w.waitForTimeout(3000); if (fs.existsSync(proof)) throw new Error('the changed project was built without asking'); if (!(await app.evaluate(() => globalThis.asked)).length) throw new Error('nobody was asked'); return 'asked again'; });
await step('r4-old-letters', async () => {
  await pick(good); await w.locator('.node', { hasText: 'eski.h' }).click(); await w.locator('.view-line', { hasText: 'sıcaklık' }).waitFor({ timeout: 8000 });
  await w.locator('.view-line').first().click(); await w.keyboard.press('Control+End'); await w.keyboard.type('// ek'); await w.keyboard.press('Control+s'); await w.waitForTimeout(600);
  const now = fs.readFileSync(path.join(good, 'eski.h')); if (!now.subarray(0, old.length).equals(old) || !now.includes('// ek')) throw new Error(now.toString('hex')); return 'letters and code page kept';
});
await step('r5-conflict', async () => {
  const f = path.join(good, 'Iyi.ino'); await w.locator('.tab', { hasText: 'Iyi.ino' }).click(); await w.locator('.view-line').first().click(); await w.keyboard.press('Control+Home'); await w.keyboard.type('// benim\n');
  fs.writeFileSync(f, '// baskasi\n' + empty); await w.waitForTimeout(900);
  await w.keyboard.press('Control+s'); await w.locator('.ask').waitFor(); await w.keyboard.press('Escape'); await w.waitForTimeout(600); if (!fs.readFileSync(f, 'utf8').startsWith('// baskasi')) throw new Error('the other change was lost');
  await w.locator('.view-line').first().click(); await w.keyboard.press('Control+s'); await w.locator('.ask button.main').click(); await w.waitForTimeout(600); if (!fs.readFileSync(f, 'utf8').startsWith('// benim')) throw new Error('own text was not saved'); return 'asked, both answers work';
});
await step('r6-outside', async () => { const r = await w.evaluate((f) => window.ide.call('fs.write', f, 'x').then(() => 'written', (e) => e.message), path.join(root, 'work', 'outside.txt')); if (r !== 'OUTSIDE_PROJECT' || fs.existsSync(path.join(root, 'work', 'outside.txt'))) throw new Error(r); return r; });
await step('r7-kill-engine', async () => { const [pid] = kids('arduino-cli.exe'); if (!pid) throw new Error('engine not found'); process.kill(pid); await w.waitForTimeout(700); await w.getByText('Motor hazır').waitFor({ timeout: 300000 }); const again = kids('arduino-cli.exe'); if (again.includes(pid) || !again.length) throw new Error('same process'); return `new engine, ${await build()}`; });
await step('r8-kill-clangd', async () => { await codeReady(); const pids = kids('clangd.exe'); if (!pids.length) throw new Error('clangd not found'); pids.forEach((p) => process.kill(p)); await w.waitForTimeout(3500); if (!kids('clangd.exe').length) throw new Error('clangd did not come back'); await w.locator('.view-line').first().click(); await w.keyboard.press('Control+End'); await w.keyboard.type('int x = yok_boyle;'); await w.locator('.btabs button', { hasText: 'Sorunlar' }).click(); await w.locator('.prob', { hasText: 'yok_boyle' }).waitFor({ timeout: 20000 }); await w.locator('.view-line').first().click(); await w.keyboard.press('Control+z'); return 'checks work again'; });
await step('r9-second-start', async () => {
  const p = spawn(createRequire(import.meta.url)('electron'), [appDir, path.join(other, 'Diger.ino')], { env, stdio: 'ignore' }); const code = await new Promise((ok) => { p.once('exit', ok); setTimeout(() => ok('still running'), 15000); });
  if (code === 'still running') { p.kill(); throw new Error('two copies run'); } await w.locator('.tab.on', { hasText: 'Diger.ino' }).waitFor({ timeout: 15000 }); return 'the running copy opened the project';
});
await step('r10-example', async () => { await w.locator('.tab.on .x').click(); await w.locator('.welcome button', { hasText: 'Sıcaklık ölçümü' }).click(); await w.locator('.tab.on', { hasText: 'Birim_Test.ino' }).waitFor({ timeout: 10000 }); await w.locator('.step').nth(1).waitFor(); const r = await build(); await w.locator('nav').getByRole('button', { name: 'Simülatör ve testler' }).click(); await w.getByRole('button', { name: 'Tümünü çalıştır' }).click(); await w.locator('.tres').nth(1).waitFor({ timeout: 60000 }); const t = (await w.locator('.trun').innerText()).replace(/\s+/g, ' '); if (!/2\/2/.test(t)) throw new Error(t); await w.locator('nav').getByRole('button', { name: 'Flash / RAM' }).click(); await w.getByRole('button', { name: 'Dışa aktar' }).click(); await w.locator('.toast', { hasText: 'Kopyalandı' }).waitFor(); const out = path.join(work, 'projects', 'Birim_Test', 'build', 'arduino.avr.uno'); return `${r}; ${t.slice(0, 30)}; ${fs.readdirSync(out).length} files exported`; });
await step('r11-soak', async () => {
  await pick(loud); await w.locator('header .btn').click(); await w.locator('.ln').nth(20).waitFor({ timeout: 60000 });
  const memory = () => app.evaluate(({ app: a }) => a.getAppMetrics().reduce((n, m) => n + m.memory.workingSetSize, 0) / 1024), read = async () => Number((await w.locator('.ln').last().evaluate((e) => { const c = e.cloneNode(true); c.querySelectorAll('i').forEach((x) => x.remove()); return c.textContent; })).trim());
  await w.waitForTimeout(30000); const m = [await memory()], first = await read();
  for (let i = 0; i < minutes; i++) { await w.waitForTimeout(60000); m.push(await memory()); }
  const probe = () => w.evaluate(() => new Promise((ok) => { const t = performance.now(); requestAnimationFrame(() => requestAnimationFrame(() => ok(Math.round(performance.now() - t)))); }));
  const before = [await probe(), await probe()], inside = await w.evaluate(() => new Promise((ok) => { window.__busy = []; new PerformanceObserver((l) => l.getEntries().forEach((e) => window.__busy.push(Math.round(e.duration)))).observe({ entryTypes: ['longtask'] }); const b = (x) => [...document.querySelectorAll('.btabs button')].find((y) => y.textContent.includes(x)), t = performance.now(); b('Çıktı').click(); requestAnimationFrame(() => requestAnimationFrame(() => { const d = Math.round(performance.now() - t); b('Seri monitör').click(); setTimeout(() => ok(d), 1000); })); })), outLength = await w.evaluate(() => document.querySelector('.out')?.innerText.length ?? 0);
  const t = Date.now(); await w.locator('.btabs button', { hasText: 'Çıktı' }).click(); const click = Date.now() - t; await w.locator('.btabs button', { hasText: 'Seri monitör' }).click(); const last = await read();
  if (!(last > first)) throw new Error('data stopped'); if (m.at(-1) > m[0] * 1.6 + 150) throw new Error('memory grows: ' + m.map(Math.round));
  return `${minutes} min, ${(last - first).toLocaleString()} lines, memory MB ${m.map(Math.round).join(' ')}, pictures ${before} ms, click inside ${inside} ms, by mouse ${click} ms, busy ${await w.evaluate(() => window.__busy)}, output ${outLength}`;
});
await app.close(); await new Promise((r) => setTimeout(r, 2500));
await step('r12-nothing-left', async () => { const n = execFileSync('powershell', ['-NoProfile', '-Command', `@(Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq ${pid} }).Count`], { encoding: 'utf8' }).trim(); if (n !== '0') throw new Error(n + ' programs still run'); return 'no helper program left'; });
console.log('page errors:', errors.join(' | ') || 'none'); console.log(failed ? `${failed} FAILED` : 'ALL PASSED'); process.exit(failed ? 1 : 0);
