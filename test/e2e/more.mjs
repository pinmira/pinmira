// Second walkthrough: languages, themes, small window, detached monitor, library install and
// debugging a simulated Pico through the UI. Usage: node more.mjs <screenshot dir>
// Needs PINMIRA_E2E: a folder with installed packages in data/ (arduino:avr, rp2040:rp2040) and room for work files.
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), shots = process.argv[2], root = process.env.PINMIRA_E2E;
if (!root || !shots) { console.error('Set PINMIRA_E2E and give a screenshot folder.'); process.exit(2); }
const work = path.join(root, 'work', 'e2e2'); fs.rmSync(work, { recursive: true, force: true });
const uno = path.join(work, 'Olcum'), pico = path.join(work, 'PicoDebug'), profile = path.join(work, 'profile');
for (const d of [uno, pico, profile]) fs.mkdirSync(d, { recursive: true });
fs.writeFileSync(path.join(uno, 'Olcum.ino'), 'void setup() {\n  Serial.begin(115200);\n  Serial.println("Backtrace: 0x400d1234:0x3ffb0000");\n}\n\nvoid loop() {\n  Serial.println(analogRead(A0));\n  delay(100);\n}\n');
fs.copyFileSync(path.join(appDir, 'test/fixtures/PicoDebug/PicoDebug.ino'), path.join(pico, 'PicoDebug.ino'));
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'en', theme: 'light', recent: [uno, pico], boards: { [uno]: { fqbn: 'arduino:avr:uno', port: '', programmer: '' }, [pico]: { fqbn: 'rp2040:rp2040:rpipico', port: '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } });
const w = await app.firstWindow(), logs = []; w.on('console', (m) => logs.push(m.type() + ' ' + m.text())); w.on('pageerror', (e) => logs.push('PAGEERROR ' + e.message));
fs.rmSync(path.join(root, 'user', 'libraries', 'AUnit'), { recursive: true, force: true }); // Left by an interrupted run.
let failed = 0;
const shot = (n, p = w) => p.screenshot({ path: path.join(shots, n + '.png') }).catch(() => {});
const step = async (name, f) => { const t = Date.now(); try { const r = await f(); console.log('OK  ', name, `${Date.now() - t}ms`, r ?? ''); } catch (e) { failed++; console.log('FAIL', name, e.message.split('\n').slice(0, 4).join(' | ')); } await shot(name); };
const size = (width, height) => app.evaluate(({ BrowserWindow }, [a, b]) => BrowserWindow.getAllWindows()[0].setContentSize(a, b), [width, height]);
/** Elements whose text is cut off or that leave the window. */
const cut = () => w.evaluate(() => [...document.querySelectorAll('header *, nav *, .btabs *, .bar2 *, footer *, .phead *')].filter((e) => { const r = e.getBoundingClientRect(); return r.width > 0 && e.children.length === 0 && (r.right > innerWidth + 1 || r.bottom > innerHeight + 1 || (e.scrollWidth > e.clientWidth + 2 && getComputedStyle(e).overflow !== 'visible' && e.tagName !== 'INPUT' && e.tagName !== 'SELECT')); }).map((e) => `${e.className || e.tagName}:${(e.textContent ?? '').slice(0, 30)}`));
const nav = (n) => w.locator('nav').getByRole('button', { name: n, exact: true }).click();
await step('20-en-light', async () => { await w.getByText('Engine ready').waitFor({ timeout: 90000 }); await w.locator('.recent', { hasText: 'Olcum' }).click(); await w.locator('.tab.on').waitFor(); await w.locator('.step b', { hasText: /uno/i }).waitFor({ timeout: 15000 }); await w.locator('footer .dot.ok', { hasText: 'Code check' }).waitFor({ timeout: 60000 }); return 'cut: ' + JSON.stringify(await cut()); });
await step('21-sim-light', async () => { await w.getByRole('button', { name: 'Simulate', exact: true }).click(); await w.locator('.ln', { hasText: /^\S+\s*\d+$/ }).first().waitFor({ timeout: 90000 }); await w.locator('.warnbox', { hasText: 'crashed' }).waitFor({ timeout: 5000 }); await w.waitForTimeout(800); });
await step('22-laptop', async () => { await size(1093, 574); await w.waitForTimeout(500); const bad = await cut(); await w.locator('.btabs button', { hasText: 'Plotter' }).click(); await w.waitForTimeout(700); await shot('22b-laptop-plot'); return 'cut: ' + JSON.stringify([bad, await cut()]); });
await step('23-min', async () => { await size(900, 560); await w.waitForTimeout(500); return 'cut: ' + JSON.stringify(await cut()); });
await step('24-simple', async () => { await size(1384, 841); await w.getByRole('button', { name: 'Stop simulator' }).click(); await nav('Settings'); await w.getByLabel('Simple mode').check(); await w.waitForTimeout(400); return (await w.locator('nav button').count()) + ' rail buttons'; });
await step('25-normal', async () => { await w.getByLabel('Simple mode').uncheck(); await w.waitForTimeout(300); return (await w.locator('nav button').count()) + ' rail buttons'; });
await step('26-library', async () => {
  await nav('Libraries'); await w.getByPlaceholder('Search libraries').fill('AUnit');
  const card = w.locator('.pkg').filter({ has: w.locator('b', { hasText: /^AUnit$/ }) });
  await card.waitFor({ timeout: 30000 });
  await card.getByRole('button', { name: 'Install', exact: true }).click();
  await card.getByRole('button', { name: 'Remove' }).waitFor({ timeout: 90000 });
  const there = fs.existsSync(path.join(root, 'user', 'libraries', 'AUnit')); await shot('26b-installed');
  await card.getByRole('button', { name: 'Remove' }).click(); await w.locator('.ask', { hasText: 'AUnit' }).waitFor(); await shot('26c-ask'); await w.locator('.ask button', { hasText: 'Cancel' }).click();
  if (!(await card.getByRole('button', { name: 'Remove' }).count())) throw new Error('removed although cancelled');
  await card.getByRole('button', { name: 'Remove' }).click(); await w.locator('.ask button', { hasText: 'Remove' }).click();
  await card.getByRole('button', { name: 'Install', exact: true }).waitFor({ timeout: 60000 });
  return `on disk after install ${there}, after remove ${fs.existsSync(path.join(root, 'user', 'libraries', 'AUnit'))}`;
});
await step('27-detach', async () => { await w.locator('.btabs button', { hasText: 'Serial monitor' }).click(); const [d] = await Promise.all([app.waitForEvent('window'), w.getByRole('button', { name: 'Open in its own window' }).click()]); await d.locator('.mon').waitFor({ timeout: 10000 }); await d.waitForTimeout(500); await shot('27b-window', d); const n = await d.locator('.bar2 select').count(); await d.close(); return n + ' selects'; });
await step('28-pico', async () => {
  await app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, pico);
  await w.locator('.project').click(); await w.locator('.tab.on', { hasText: 'PicoDebug.ino' }).waitFor({ timeout: 15000 });
  await w.locator('.step b', { hasText: /pico/i }).first().waitFor({ timeout: 20000 });
  await w.getByRole('button', { name: 'Simulate', exact: true }).click(); await w.locator('.ln', { hasText: /\d+$/ }).nth(20).waitFor({ timeout: 900000 });
  await nav('Simulator and tests'); await w.locator('.leds button', { hasText: 'GP25' }).waitFor(); await w.waitForTimeout(1200);
  const speed = await w.locator('aside .dim', { hasText: ' s · ×' }).innerText(); await shot('28a-pico-sim'); await w.getByRole('button', { name: 'Stop simulator' }).click();
  return speed;
});
await step('28c-pico-debug', async () => {
  await nav('Debug'); await w.locator('.margin .line-numbers', { hasText: /^5$/ }).click();
  await w.getByRole('button', { name: 'Start in the simulator' }).click(); await w.locator('.stopline').waitFor({ timeout: 900000 });
  const vars = (await w.locator('.vars').first().innerText()).replace(/\s+/g, ' '), stack = (await w.locator('.hit').allInnerTexts()).slice(0, 2).join(' < ');
  await w.getByPlaceholder(/expression/i).fill('counter + 40'); await w.keyboard.press('Enter'); await w.locator('.vars em', { hasText: /^40$/ }).waitFor({ timeout: 5000 });
  await w.locator('footer .dot.ok', { hasText: 'Code check' }).waitFor({ timeout: 90000 });
  await shot('28b-paused');
  await w.getByRole('button', { name: 'Step over' }).click(); await w.waitForTimeout(800);
  const line = await w.locator('.hit.on').first().innerText();
  await w.getByRole('button', { name: 'Resume' }).click(); await w.locator('.stopline').waitFor({ timeout: 10000 }); await w.waitForTimeout(500); const serial = (await w.locator('.ln').allInnerTexts()).slice(0, 2).join(' / ');
  await w.locator('.dbar').getByRole('button', { name: 'Stop' }).click(); await w.getByRole('button', { name: 'Start in the simulator' }).waitFor({ timeout: 10000 });
  return `${vars} | ${stack} | then ${line} | serial ${serial}`;
});
// A server that does not exist must give a clear message.
await step('28d-no-server', async () => {
  await w.locator('summary', { hasText: 'Advanced' }).click(); await w.getByPlaceholder('localhost:3333').fill('127.0.0.1:3398');
  await w.getByRole('button', { name: 'Start on the board' }).click(); await w.locator('.toast.bad').last().waitFor({ timeout: 900000 });
  return w.locator('.toast.bad').last().innerText();
});
await step('28e-data', async () => {
  fs.mkdirSync(path.join(pico, 'data')); fs.writeFileSync(path.join(pico, 'data', 'a.txt'), 'hello');
  await nav('Boards'); await w.locator('summary', { hasText: 'data folder' }).click(); await w.getByRole('button', { name: 'Only create the image' }).click({ timeout: 20000 });
  await w.locator('.toast.bad').last().waitFor({ timeout: 20000 }); return w.locator('.toast.bad').last().innerText();
});
// Crash the page with unsaved text, then start again: the text must be back and the file untouched.
await step('29-crash', async () => {
  const ino = path.join(pico, 'PicoDebug.ino'), before = fs.readFileSync(ino, 'utf8');
  await w.locator('.monaco-editor .view-line').first().click(); await w.keyboard.press('Control+Home'); await w.keyboard.type('// not saved\n'); await w.waitForTimeout(800);
  await app.evaluate(({ BrowserWindow }) => { BrowserWindow.getAllWindows()[0].webContents.forcefullyCrashRenderer(); });
  await new Promise((ok) => setTimeout(ok, 4000));
  const title = await app.evaluate(({ BrowserWindow }) => BrowserWindow.getAllWindows()[0].webContents.executeJavaScript("document.querySelectorAll('.recent').length"));
  await app.close();
  const again = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } });
  const x = await again.firstWindow();
  await x.locator('.recent', { hasText: 'PicoDebug' }).click({ timeout: 20000 }); await x.locator('.dirty').waitFor({ timeout: 20000 });
  const text = (await x.locator('.monaco-editor .view-lines').innerText()).replace(/\u00a0/g, ' '); await shot('29b-restored', x); await again.close();
  if (!text.includes('// not saved') || fs.readFileSync(ino, 'utf8') !== before || !title) throw new Error(`text ${text.slice(0, 40)}, reloaded page items ${title}`);
  return 'page reloaded by itself, text back after restart; ' + fs.readFileSync(path.join(profile, 'crash.log'), 'utf8').trim();
});
await app.close().catch(() => {});
console.log('console:', logs.length ? logs.slice(0, 15).join('\n') : 'clean'); console.log(failed ? `${failed} FAILED` : 'ALL PASSED'); process.exit(failed ? 1 : 0);
