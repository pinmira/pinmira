// Measures how fast the window answers while a program sends data at full speed: the time from a click to the
// next picture, and how long the window was busy in one piece. REST: minutes without any click first.
// Usage: PINMIRA_E2E=<folder> [MINUTES=4] [REST=0] node latency.mjs
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), root = process.env.PINMIRA_E2E, minutes = Number(process.env.MINUTES ?? 4); if (!root) { console.error('Set PINMIRA_E2E.'); process.exit(2); }
const work = path.join(root, 'work', 'latency'), loud = path.join(work, 'Hizli'), profile = path.join(work, 'profile'); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(loud, { recursive: true }); fs.mkdirSync(profile);
fs.writeFileSync(path.join(loud, 'Hizli.ino'), 'unsigned long n = 0;\nvoid setup() { Serial.begin(2000000); }\nvoid loop() { Serial.println(n++); }\n');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [loud], boards: { [loud]: { fqbn: 'arduino:avr:uno', port: '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(work, 'projects') } }), w = await app.firstWindow();
await w.locator('.recent', { hasText: 'Hizli' }).click(); await w.locator('.tab.on').waitFor(); await w.locator('footer .dot.ok').first().waitFor({ timeout: 120000 }); await w.waitForTimeout(3000); await w.locator('header .btn').click(); await w.locator('.ln').nth(20).waitFor({ timeout: 90000 });
await w.evaluate(() => { window.__busy = []; new PerformanceObserver((l) => l.getEntries().forEach((e) => window.__busy.push(Math.round(e.duration)))).observe({ entryTypes: ['longtask'] }); });
const inside = (name) => w.evaluate((name) => new Promise((ok) => { const b = [...document.querySelectorAll('.btabs button')].find((x) => x.textContent.includes(name)), t = performance.now(); setTimeout(() => { b.click(); requestAnimationFrame(() => requestAnimationFrame(() => ok(Math.round(performance.now() - t)))); }, 0); }), name);
const rest = Number(process.env.REST ?? 0); if (rest) {
  await w.locator('nav').getByRole('button', { name: 'Flash / RAM' }).click(); await w.waitForTimeout(rest * 60000); const seen = await w.evaluate(() => document.visibilityState), out = [];
  for (const n of ['Çıktı', 'Seri monitör', 'Çıktı', 'Seri monitör']) { const t = Date.now(); await w.evaluate(() => 1); const e = Date.now() - t, f = await w.evaluate(() => new Promise((ok) => { const t = performance.now(); requestAnimationFrame(() => requestAnimationFrame(() => ok(Math.round(performance.now() - t)))); })), u = Date.now(); await w.locator('.btabs button', { hasText: n }).click(); out.push(`call ${e} two pictures ${f} mouse ${Date.now() - u}`); }
  console.log(`after ${rest} min of rest (${seen}): ${out.join(' | ')}`);
}
let worst = 0; const max = (l) => l.reduce((a, b) => Math.max(a, b), 0);
for (let i = 0; i < minutes * 3; i++) {
  await w.waitForTimeout(18000); const a = await inside('Çıktı'), b = await inside('Seri monitör'); await w.waitForTimeout(500);
  let t = Date.now(); await w.locator('.btabs button', { hasText: 'Çıktı' }).click(); const c = Date.now() - t; t = Date.now(); await w.locator('.btabs button', { hasText: 'Seri monitör' }).click(); const d = Date.now() - t;
  const r = await w.evaluate(() => { const b = window.__busy; window.__busy = []; return { b, dom: document.querySelectorAll('*').length, lines: document.querySelector('.mon .dim:last-child')?.textContent }; }); worst = Math.max(worst, a, b);
  console.log(`${(i + 1) * 19}s inside ${a}/${b} ms, by mouse ${c}/${d} ms, busy ${r.b.length} times, longest ${max(r.b)} ms, sum ${r.b.reduce((x, y) => x + y, 0)} ms, ${r.lines}`);
}
await app.close(); fs.rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 500 }); console.log(worst < 300 ? 'ALL OK' : 'SLOW', worst, 'ms'); process.exit(worst < 300 ? 0 : 1);
