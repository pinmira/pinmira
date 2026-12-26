// Listens to connected boards with the app's own monitor. Writes nothing to them.
// Usage: PINMIRA_E2E=<folder> node board-read.mjs <screenshot dir> COM5@9600 COM6@115200
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, ...list] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'kart'), profile = path.join(work, 'profile'), sketch = path.join(work, 'Dinle');
fs.mkdirSync(shots, { recursive: true }); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(sketch); fs.writeFileSync(path.join(sketch, 'Dinle.ino'), 'void setup() {}\nvoid loop() {}\n');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [sketch], boards: { [sketch]: { fqbn: 'arduino:avr:nano:cpu=atmega328old', port: '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } }), w = await app.firstWindow();
await w.getByText('Motor hazır').waitFor({ timeout: 300000 }); await w.locator('.recent').first().click(); await w.locator('.tab.on').waitFor(); await w.waitForTimeout(2500);
console.log('ports', JSON.stringify(await w.evaluate(() => window.ide.call('boards.ports')).then((p) => p.map((x) => [x.address, x.protocolLabel, x.properties, x.boards.length]))));
await w.locator('.btabs button', { hasText: 'Seri monitör' }).click();
for (const x of list) {
  const [port, baud] = x.split('@'), sel = w.locator('.bar2').first().locator('select');
  await sel.nth(0).selectOption(port); await sel.nth(1).selectOption(baud); const t = Date.now(); await w.getByRole('button', { name: 'Bağlan', exact: true }).click(); await w.getByRole('button', { name: 'Bağlantıyı kes' }).waitFor({ timeout: 8000 }); const open = Date.now() - t;
  await w.waitForTimeout(8000); const s = await w.evaluate(() => window.ide.call('serial.now')), n = s.recent.reduce((k, c) => k + c.data.length, 0), text = Buffer.concat(s.recent.map((c) => Buffer.from(Object.values(c.data)))).toString('utf8');
  console.log(x, `opened in ${open} ms, ${n} bytes in 8 s:`, JSON.stringify(text.slice(0, 700))); await w.screenshot({ path: path.join(shots, port + '.png') });
  await w.getByRole('button', { name: 'Bağlantıyı kes' }).click(); await w.getByRole('button', { name: 'Bağlan', exact: true }).waitFor(); await w.getByRole('button', { name: 'Temizle' }).click();
}
await app.close();
