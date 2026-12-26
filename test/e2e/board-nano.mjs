// Tests upload, serial port, port hand-over, plotter and sharing on a real Nano. This REPLACES the
// program on the board: make a backup first. Usage: PINMIRA_E2E=<folder> node board-nano.mjs <shots> <port> [other port]
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, port, other] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'board2'), profile = path.join(work, 'profile'), sketch = path.join(work, 'NanoDene');
fs.mkdirSync(shots, { recursive: true }); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(sketch);
const code = (v) => `const int SURUM = ${v};
void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.print("hazir surum=");
  Serial.println(SURUM);
}
void loop() {
  static unsigned long son = 0;
  static bool grafik = false;
  if (Serial.available()) {
    String s = Serial.readStringUntil('\\n');
    if (s == "hizli") { for (unsigned long i = 0; i < 20000; i++) Serial.println(i); }
    else if (s == "grafik") grafik = !grafik;
    else { Serial.print("geldi "); Serial.print(s.length()); Serial.print(' '); Serial.println(s); }
  }
  if (grafik && millis() - son >= 20) {
    son = millis();
    digitalWrite(LED_BUILTIN, (son / 200) % 2);
    Serial.print("sinus="); Serial.print(sin(son / 300.0)); Serial.print(",a7="); Serial.println(analogRead(A7));
  }
}
`;
fs.writeFileSync(path.join(sketch, 'NanoDene.ino'), code(1));
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [sketch], boards: { [sketch]: { fqbn: 'arduino:avr:nano:cpu=atmega328old', port, programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: process.env.BOARD_DATA ?? path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } }), w = await app.firstWindow(); let failed = 0;
const step = async (name, f) => { const t = Date.now(); try { const r = await f(); console.log('OK  ', name, `${Date.now() - t}ms`, r ?? ''); } catch (e) { failed++; console.log('FAIL', name, e.message.split('\n').slice(0, 4).join(' | '), (await w.locator('.out').innerText().catch(() => '')).slice(-500)); } await w.screenshot({ path: path.join(shots, name + '.png') }).catch(() => {}); };
const must = (x, m) => { if (!x) throw new Error(m); }, tab = (n) => w.locator('.btabs button', { hasText: n }).click();
/** Everything received since a moment, as text. */
const got = async () => { const s = await w.evaluate(() => window.ide.call('serial.now')); return Buffer.concat(s.recent.map((c) => Buffer.from(Object.values(c.data)))).toString('utf8'); };
const until = async (re, ms = 8000) => { for (const end = Date.now() + ms; Date.now() < end;) { const t = await got(), m = re.exec(t); if (m) return m; await w.waitForTimeout(100); } throw new Error('not received: ' + re + ' in ' + JSON.stringify((await got()).slice(-200))); };
const say = async (t) => { await w.getByPlaceholder('Karta gönderilecek yazı').fill(t); await w.keyboard.press('Enter'); };
/** Writing is only allowed to the one port that was named. */
const onlyPort = async () => { const v = (await w.locator('.step').first().innerText()).split('\n').at(-1).trim(); if (v !== port) throw new Error(`STOP: the port is ${v}, not ${port}`); };
const upload = async () => { await tab('Çıktı'); await onlyPort(); await w.locator('.step').nth(2).click(); await w.waitForTimeout(500); await w.waitForFunction(() => /Yükleme (tamam|başarısız)/.test(document.querySelector('.out')?.innerText ?? ''), undefined, { timeout: 90000 }); const o = await w.locator('.out').innerText(); must(/Yükleme tamam/.test(o), 'upload failed'); };
await w.getByText('Motor hazır').waitFor({ timeout: 300000 }); await w.locator('.recent').first().click(); await w.locator('.dock .chip').waitFor({ timeout: 20000 }); await w.waitForTimeout(2500);
if (other) await step('k1-wrong-port', async () => { await tab('Seri monitör'); await w.locator('.bar2').first().locator('select').first().selectOption(other); await w.locator('.step').nth(2).click(); await w.locator('.ask').waitFor({ timeout: 8000 }).catch(async () => { await w.evaluate(() => window.ide.call('build.cancel')); await app.close(); console.log('FAIL no warning, stopped'); process.exit(1); }); const t = await w.locator('.ask b').first().innerText(); await w.screenshot({ path: path.join(shots, 'k1-soru.png') }); await w.locator('.ask button', { hasText: 'Vazgeç' }).click(); await w.waitForTimeout(1500); must(!(await w.locator('.step.busy').count()), 'went on although cancelled'); await w.locator('.bar2').first().locator('select').first().selectOption(port); await w.waitForTimeout(500); await onlyPort(); return t; });
await step('k2-upload', upload);
if (failed) { await app.close(); console.log('stopped'); process.exit(1); }
await step('k3-monitor', async () => { await onlyPort(); await tab('Seri monitör'); await w.locator('.bar2').first().locator('select').nth(1).selectOption('115200'); await w.getByRole('button', { name: 'Bağlan', exact: true }).click(); return (await until(/hazir surum=(\d)/))[0]; });
await step('k4-both-ways', async () => { await say('Merhaba ğüşiöç'); return (await until(/geldi (\d+) Merhaba ğüşiöç/))[0]; });
await step('k5-fast', async () => { await tab('Seri monitör'); await say('hizli'); const t = Date.now(); await until(/\n19999\r\n/, 30000); const s = await w.evaluate(() => window.ide.call('serial.now')), n = (await got()).split(/\r?\n/).filter((x) => /^\d+$/.test(x)).map(Number), i0 = n.indexOf(0), list = n.slice(i0); let gaps = 0; list.forEach((x, i) => { if (x !== i) gaps++; }); must(list.length >= 20000 && !gaps, `${list.length} lines, ${gaps} wrong`); return `20000 lines in order in ${((Date.now() - t) / 1000).toFixed(1)} s, dropped ${s.state.dropped}`; });
await step('k6-hand-over', async () => { fs.writeFileSync(path.join(sketch, 'NanoDene.ino'), code(2)); await w.waitForTimeout(1200); await upload(); const m = await until(/hazir surum=2/, 10000); must((await w.evaluate(() => window.ide.call('serial.now'))).state.open, 'port not taken back'); return 'port given away and taken back, ' + m[0]; });
await step('k7-plotter', async () => { await tab('Seri monitör'); await say('grafik'); await tab('Grafik'); await w.waitForTimeout(6000); const t = (await w.locator('.plot table').innerText()).replace(/\s+/g, ' '); must(/sinus/.test(t) && /a7/.test(t), t); return t; });
await step('k8-share', async () => {
  await tab('Seri monitör'); await say('grafik'); await w.getByRole('button', { name: 'Paylaş' }).click(); await w.waitForTimeout(500); const p = (await w.evaluate(() => window.ide.call('serial.now'))).state.shared; must(p, 'not shared');
  const c = net.connect(p, '127.0.0.1'); let s = ''; c.on('data', (d) => { s += d; }); await new Promise((ok) => c.once('connect', ok)); c.write('disaridan\n'); for (let i = 0; i < 50 && !/geldi 9 disaridan/.test(s); i++) await w.waitForTimeout(100); c.destroy(); must(/geldi 9 disaridan/.test(s), JSON.stringify(s.slice(-200))); return 'another program wrote to the board and read the answer';
});
await step('k9-close', async () => { await w.getByRole('button', { name: 'Bağlantıyı kes' }).click(); await w.getByRole('button', { name: 'Bağlan', exact: true }).waitFor(); });
await app.close(); console.log(failed ? `${failed} FAILED` : 'ALL PASSED'); process.exit(failed ? 1 : 0);
