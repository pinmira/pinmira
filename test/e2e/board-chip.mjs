// Reads the program of a connected Nano through the app. Writes nothing. Usage: PINMIRA_E2E=<folder> node board-chip.mjs <shots> <port>
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, port] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'board3'), profile = path.join(work, 'profile'), sketch = path.join(work, 'Oku');
fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(sketch); fs.writeFileSync(path.join(sketch, 'Oku.ino'), 'void setup() {}\nvoid loop() {}\n');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [sketch], boards: { [sketch]: { fqbn: 'arduino:avr:nano:cpu=atmega328old', port, programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: process.env.BOARD_DATA ?? path.join(root, 'data'), PINMIRA_USER: path.join(work, 'user') } }), w = await app.firstWindow();
await app.evaluate(({ app: a }, d) => a.setPath('documents', d), work);
await w.getByText('Motor hazır').waitFor({ timeout: 300000 }); await w.locator('.recent').first().click(); await w.locator('.dock .chip').waitFor({ timeout: 30000 }); await w.waitForTimeout(2500);
await w.locator('nav').getByRole('button', { name: 'Kartlar', exact: true }).click(); await w.locator('summary', { hasText: 'Kartın içindeki program' }).click(); const t = Date.now(); await w.getByRole('button', { name: 'Kartı oku' }).click();
await w.locator('.chipbox').or(w.locator('.toast.bad')).first().waitFor({ timeout: 90000 }); console.log(((Date.now() - t) / 1000).toFixed(1) + ' s', (await w.locator('.chipbox').innerText().catch(() => 'no result')).replace(/\s+/g, ' ').slice(0, 700)); if (await w.locator('.toast.bad').count()) console.log('TOAST', await w.locator('.toast.bad').first().innerText(), (await w.locator('.out').innerText()).slice(-500));
await w.locator('.chipbox summary').click().catch(() => {}); await w.waitForTimeout(300); await w.screenshot({ path: path.join(shots, 'oku.png') });
const d = path.join(work, 'Pinmira', 'boards'); if (fs.existsSync(d)) for (const x of fs.readdirSync(d)) for (const f of fs.readdirSync(path.join(d, x))) console.log(x, f, fs.statSync(path.join(d, x, f)).size);
await w.getByRole('button', { name: 'Çip komutlarını göster' }).click().catch(() => {}); await w.waitForTimeout(1500); await w.screenshot({ path: path.join(shots, 'komutlar.png') }); await app.close();
