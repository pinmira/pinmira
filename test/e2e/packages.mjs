// Installs board packages through the app itself, with all its repairs, and builds a program for up to two boards of each.
// Usage: PINMIRA_E2E=<folder with much space> node packages.mjs <result.tsv> vendor:arch [vendor:arch ...]   (needs the internet)
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [out, ...ids] = process.argv.slice(2), root = path.join(process.env.PINMIRA_E2E, 'paketapp'), data = path.join(root, 'data'), profile = path.join(root, 'profile'), user = path.join(root, 'user');
const community = JSON.parse(fs.readFileSync(path.join(appDir, 'resources/community.json'), 'utf8')), repairs = JSON.parse(fs.readFileSync(path.join(appDir, 'resources/repairs.json'), 'utf8')), own = [...fs.readFileSync(path.join(appDir, 'src/main/settings.ts'), 'utf8').matchAll(/'(https:\/\/[^']+\.json)'/g)].map((m) => m[1]);
const LED = '#ifndef LED_BUILTIN\n#define LED_BUILTIN 2\n#endif\nint sayac = 0;\nvoid setup() {\n  pinMode(LED_BUILTIN, OUTPUT);\n}\nvoid loop() {\n  digitalWrite(LED_BUILTIN, sayac % 2 ? HIGH : LOW);\n  sayac++;\n  delay(500);\n}\n', serial = (c) => `void setup() {\n  Serial${c ? '_' : '.'}begin(9600);\n}\nvoid loop() {\n  Serial${c ? '_println_s' : '.println'}("selam");\n  delay(1000);\n}\n`;
/** Boards with an interface of their own. */
const SIMBA = { Isik: 'int main() {\n  struct pin_driver_t led;\n  sys_start();\n  pin_init(&led, &pin_led_dev, PIN_OUTPUT);\n  while (1) {\n    pin_toggle(&led);\n    thrd_sleep_ms(500);\n  }\n  return 0;\n}\n' };
const SPECIAL = { 'Cosa:avr': { Isik: '#include "Cosa/OutputPin.hh"\nOutputPin led(Board::LED);\nvoid setup() {\n}\nvoid loop() {\n  led.toggle();\n  delay(500);\n}\n' }, 'Simba:avr': SIMBA, 'Simba:esp': SIMBA, 'Simba:sam': SIMBA, 'move38:avr': { Oyuncak: 'void setup() {\n}\nvoid loop() {\n  setColor(RED);\n}\n' } };
const row = (...x) => { const l = x.map((y) => String(y).replace(/\s+/g, ' ').slice(0, 260)).join('\t'); fs.appendFileSync(out, l + '\n'); console.log(l); };
const free = () => { const s = fs.statfsSync(process.env.PINMIRA_E2E); return s.bavail * s.bsize / 2 ** 30; };
for (const id of ids) {
  const t = Date.now(), p = community.find((x) => x.packs.some((y) => y.id === id)), r = repairs[id] ?? {}; fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 1000 }); for (const d of [data, profile, user]) fs.mkdirSync(d, { recursive: true });
  for (let i = 0; free() < 3.5; i++) { if (i > 60) { console.log('DISK'); process.exit(1); } if (!i) console.log('waits for space'); await new Promise((r) => setTimeout(r, 60000)); }
  const sketches = SPECIAL[id] ?? { Isik: LED, Seri: serial(r.c) }; for (const [n, s] of Object.entries(sketches)) { fs.mkdirSync(path.join(user, n)); fs.writeFileSync(path.join(user, n, n + '.ino'), s); }
  fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', codeCheck: false, dataDir: data, userDir: user, urls: [...new Set(p ? [p.url, ...(r.lists ?? [])] : own)] }));
  const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: data, PINMIRA_USER: user, PINMIRA_NO_DRIVERS: '1' } }), w = await app.firstWindow(), call = (n, ...a) => w.evaluate(([n, a]) => window.ide.call(n, ...a), [n, a]);
  try {
    await w.locator('footer .dot.ok').first().waitFor({ timeout: 300000 }); let item; for (let i = 0; i < 90 && !item; i++) { item = (await call('platforms.list').catch(() => [])).find((x) => x.id === id); if (!item) await w.waitForTimeout(1000); }
    if (!item) { row(id, '-', 'LISTEDE YOK', ''); continue; }
    const e = await call('platforms.install', id, item.latest).then(() => '', (x) => x.message); if (e) { row(id, '-', 'KURULAMADI', e.replace(/^.*?Error: /, '')); continue; }
    const boards = (await call('boards.all')).filter((b) => b.fqbn.startsWith(id + ':')); if (!boards.length) { row(id, '-', 'KART YOK', ''); continue; }
    for (const b of new Set([boards[0], boards[Math.floor(boards.length / 2)]].map((x) => x.fqbn))) {
      let usb = ''; const bad = []; for (const n of Object.keys(sketches)) { const make = () => call('build.compile', { sketch: path.join(user, n), fqbn: b }).catch((x) => ({ ok: false, error: x.message, diagnostics: [] })), ino = path.join(user, n, n + '.ino'), was = fs.readFileSync(ino, 'utf8'); let c = await make(); if (!c.ok && /nrf52/i.test(id)) { fs.writeFileSync(ino, '#include <Adafruit_TinyUSB.h>\n' + was); c = await make(); fs.writeFileSync(ino, was); if (c.ok) usb = ' TinyUSB satiri ile'; } if (!c.ok) bad.push(`${n}: ${c.diagnostics.find((d) => /error/i.test(d.severity))?.message ?? c.error}`); }
      row(id, b, !bad.length ? 'DERLENDI' + usb : bad.length < Object.keys(sketches).length ? 'KISMEN' : 'DERLENMEDI', bad.join(' | '), `${boards.length} kart`, `${Math.round((Date.now() - t) / 1000)}s`);
    }
  } catch (x) { row(id, '-', 'DENEME HATASI', x.message); } finally { await app.close().catch(() => {}); }
}
fs.rmSync(root, { recursive: true, force: true, maxRetries: 5, retryDelay: 1000 });
