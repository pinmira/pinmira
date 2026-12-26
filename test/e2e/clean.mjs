// Runs the packaged app as on a computer that has never seen Arduino IDE: empty user folders, a PATH
// with Windows only, no program folder. Installs the board package from the board picker, then builds,
// checks the code, adds a library and simulates. Needs internet. Windows only.
// Usage: node clean.mjs <app folder> <empty work folder> <screenshot dir>
import { _electron } from 'playwright-core';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
const [dir, base, shots] = process.argv.slice(2).map((x) => path.resolve(x));
if (fs.existsSync(base) && fs.readdirSync(base).length) { console.error('The work folder is not empty: ' + base); process.exit(2); }
const home = path.join(base, 'Ayşe Gül'), local = path.join(home, 'AppData', 'Local'), docs = path.join(home, 'Belgeler'), sketch = path.join(docs, 'Isik');
for (const d of [local, sketch, path.join(base, 'Program Files')]) fs.mkdirSync(d, { recursive: true }); fs.mkdirSync(shots, { recursive: true });
fs.writeFileSync(path.join(sketch, 'Isik.ino'), 'int sayac = 0;\n\nvoid setup() {\n  Serial.begin(115200);\n  pinMode(LED_BUILTIN, OUTPUT);\n}\n\nvoid loop() {\n  digitalWrite(LED_BUILTIN, sayac % 2);\n  Serial.println(sayac++);\n  delay(200);\n}\n');
const sys = process.env.SystemRoot, env = { SystemRoot: sys, SystemDrive: process.env.SystemDrive, ComSpec: process.env.ComSpec, USERNAME: 'test', PATH: `${sys}\\System32;${sys}`, PATHEXT: process.env.PATHEXT, TEMP: path.join(local, 'Temp'), TMP: path.join(local, 'Temp'), USERPROFILE: home, LOCALAPPDATA: local, APPDATA: path.join(home, 'AppData', 'Roaming'), ProgramData: process.env.ProgramData, ProgramFiles: path.join(base, 'Program Files'),
  // The driver installer of the board package asks for administrator rights; a test must not open that window.
  PROCESSOR_ARCHITECTURE: process.env.PROCESSOR_ARCHITECTURE, PINMIRA_NO_DRIVERS: '1',
  // Windows reports these two places without looking at the environment, so they are given here.
  PINMIRA_PROFILE: path.join(home, 'AppData', 'Roaming', 'Pinmira'), PINMIRA_USER: path.join(docs, 'Arduino') };
fs.mkdirSync(env.TEMP, { recursive: true });
const app = await _electron.launch({ executablePath: path.join(dir, 'Pinmira.exe'), env });
const w = await app.firstWindow(); let failed = 0;
const step = async (name, f) => { const t = Date.now(); try { console.log('OK  ', name, `${((Date.now() - t) / 1000).toFixed(1)}s`.replace('0.0s', ''), (await f()) ?? '', `${((Date.now() - t) / 1000).toFixed(1)} s`); } catch (e) { failed++; console.log('FAIL', name, e.message.split('\n').slice(0, 4).join(' | '), '|', (await w.locator('.toasts').innerText().catch(() => '')).slice(0, 300)); } await w.screenshot({ path: path.join(shots, name + '.png') }).catch(() => {}); };
await step('1-engine', async () => { await w.locator('footer .dot.ok').first().waitFor({ timeout: 300000 }); const s = await w.evaluate(() => window.ide.call('settings.get')); if (!s.dataDir.startsWith(local)) throw new Error('data folder is ' + s.dataDir); await w.evaluate(() => window.ide.call('settings.set', { language: 'tr' })); await w.reload(); await w.locator('footer .dot.ok').first().waitFor(); return s.dataDir; });
await step('2-project', async () => { await app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, sketch); await w.locator('.project').click(); await w.locator('.tab.on').waitFor({ timeout: 15000 }); });
await step('3-board', async () => { await w.locator('.step').first().click(); await w.locator('.picker input').fill('arduino uno'); const b = w.locator('.brow.add').filter({ has: w.locator('b', { hasText: /^Arduino Uno$/i }) }).first(); await b.waitFor({ timeout: 60000 }); await w.screenshot({ path: path.join(shots, '3-picker.png') }); await b.click(); await w.locator('.step b', { hasText: /Arduino Uno/i }).waitFor({ timeout: 600000 }); });
await step('4-build', async () => { await w.locator('.step').nth(1).click(); await w.locator('.out', { hasText: /Derleme (tamam|başarısız)/ }).waitFor({ timeout: 120000 }); const o = await w.locator('.out').innerText(); if (/başarısız/.test(o)) throw new Error(o.slice(-600)); return o.trim().split('\n').pop(); });
await step('5-code', async () => { await w.locator('footer .dot.ok', { hasText: 'Kod denetimi' }).waitFor({ timeout: 90000 }); const p = execFileSync('powershell', ['-NoProfile', '-Command', "(Get-Process clangd,arduino-cli -ErrorAction SilentlyContinue).Path | Sort-Object -Unique"], { encoding: 'utf8' }).trim().split(/\r?\n/).filter((x) => x.toLowerCase().startsWith(dir.toLowerCase())); if (p.length < 2) throw new Error('own programs: ' + p.join(', ')); await w.locator('.view-line', { hasText: 'delay(200)' }).click(); await w.keyboard.press('End'); await w.keyboard.type('\ndigitalWr'); await w.locator('.suggest-widget .monaco-list-row', { hasText: 'digitalWrite' }).first().waitFor({ timeout: 20000 }); await w.keyboard.press('Escape'); for (let i = 0; i < 10; i++) await w.keyboard.press('Backspace'); return p.map((x) => path.basename(x)).join(', '); });
await step('6-library', async () => { await w.locator('nav').getByRole('button', { name: 'Kütüphaneler' }).click(); await w.locator('aside input').first().fill('Servo'); const c = w.locator('.pkg').filter({ has: w.locator('b', { hasText: /^Servo$/ }) }); await c.getByRole('button', { name: 'Kur', exact: true }).click({ timeout: 60000 }); await c.getByRole('button', { name: 'Kaldır' }).waitFor({ timeout: 120000 }); return fs.readdirSync(path.join(docs, 'Arduino', 'libraries')).join(); });
await step('7-simulate', async () => { await w.locator('header .btn').click(); await w.locator('.ln', { hasText: /\d$/ }).nth(8).waitFor({ timeout: 120000 }); return (await w.locator('.ln').nth(8).innerText()).replace(/\s+/g, ' '); });
await app.close();
console.log(failed ? `${failed} FAILED` : 'PASSED'); process.exit(failed ? 1 : 0);
