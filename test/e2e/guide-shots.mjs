// Makes the pictures of the user guide in both languages, and measures where each control is so the
// guide can point at it. Usage: PINMIRA_E2E=<folder> node guide-shots.mjs
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), out = path.join(appDir, 'resources/guide/img'), root = process.env.PINMIRA_E2E;
if (!root) { console.error('Set PINMIRA_E2E.'); process.exit(2); }
if (!process.env.ONLY) fs.rmSync(out, { recursive: true, force: true });
const T = {
  tr: { proj: 'Sera', fan: 'pervane', temp: 'sicaklik', speed: 'pervaneHizi', note: 'Sıcaklığa göre pervane hızı: 0 ile 255 arası.', files: 'Dosyalar', boards: 'Kartlar', libs: 'Kütüphaneler', debug: 'Hata ayıklama', lab: 'Simülatör ve testler', mem: 'Flash / RAM', pins: 'Pin haritası', settings: 'Ayarlar', simulate: 'Simüle et', stop: 'Simülatörü durdur', plot: 'Grafik', mon: 'Seri monitör', out: 'Çıktı', prob: 'Sorunlar', startSim: 'Simülatörde başlat', cont: 'Devam', ready: 'Kod denetimi', split: 'Yan yana iki dosya', search: 'Arama', init: 'Depo oluştur', commit: 'Sürüm olarak kaydet', msg: 'Pervane hızı sıcaklığa bağlandı', find: 'Kütüphane ara', test: 'Tümünü çalıştır', example: 'Sıcaklık ölçümü', engine: 'Motor hazır' },
  en: { proj: 'Greenhouse', fan: 'fan', temp: 'temperature', speed: 'fanSpeed', note: 'Fan speed for a temperature: 0 to 255.', files: 'Files', boards: 'Boards', libs: 'Libraries', debug: 'Debug', lab: 'Simulator and tests', mem: 'Flash / RAM', pins: 'Pin map', settings: 'Settings', simulate: 'Simulate', stop: 'Stop simulator', plot: 'Plotter', mon: 'Serial monitor', out: 'Output', prob: 'Problems', startSim: 'Start in the simulator', cont: 'Resume', ready: 'Code check', split: 'Two files side by side', search: 'Search', init: 'Create a repository', commit: 'Commit', msg: 'Fan speed follows the temperature', find: 'Search libraries', test: 'Run all', example: 'Temperature with', engine: 'Engine ready' },
};
const layoutFile = path.join(appDir, 'resources/guide/layout.js'), layout = process.env.ONLY && fs.existsSync(layoutFile) ? JSON.parse(/= (\{.*\});/s.exec(fs.readFileSync(layoutFile, 'utf8'))[1]) : {};
for (const lang of ['tr', 'en']) {
  const x = T[lang], work = path.join(root, 'work', 'guide', lang), sketch = path.join(work, x.proj), profile = path.join(work, 'profile'), dir = path.join(out, lang);
  for (const d of [path.join(work)]) fs.rmSync(d, { recursive: true, force: true }); for (const d of [sketch, profile, dir]) fs.mkdirSync(d, { recursive: true });
  const F = x.fan, S = x.speed, C = x.temp;
  fs.writeFileSync(path.join(sketch, x.proj + '.ino'), `#include "${F}.h"\n\nconst int PIN = 9;\nfloat ${C} = 24;\nunsigned long last = 0;\n\nvoid setup() {\n  Serial.begin(115200);\n  pinMode(PIN, OUTPUT);\n}\n\nvoid loop() {\n  if (millis() - last < 40) return;\n  last = millis();\n  int ${F} = ${S}(${C});\n  analogWrite(PIN, ${F});\n  ${C} = 24 + 6 * sin(millis() / 900.0);\n  Serial.print("${C}:"); Serial.print(${C});\n  Serial.print(" ${F}:"); Serial.println(${F} / 10.0);\n}\n`);
  fs.writeFileSync(path.join(sketch, F + '.h'), `#pragma once\n// ${x.note}\nint ${S}(float ${C});\n`);
  fs.writeFileSync(path.join(sketch, F + '.cpp'), `#include "${F}.h"\n\nint ${S}(float ${C}) {\n  if (${C} < 22) return 0;\n  int h = (${C} - 22) * 32;\n  return h > 255 ? 255 : h;\n}\n`);
  fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: lang, theme: 'dark', recent: [sketch], codeCheck: true, boards: { [sketch]: { fqbn: 'arduino:avr:uno', port: '', programmer: '' } } }));
  const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(work, 'projects'), GIT_CONFIG_GLOBAL: path.join(work, 'none'), GIT_CONFIG_NOSYSTEM: '1' } });
  const w = await app.firstWindow(), nav = (n) => w.locator('nav').getByRole('button', { name: n, exact: true }).click(), tab = (n) => w.locator('.btabs button', { hasText: n }).click();
  await app.evaluate(({ BrowserWindow, dialog }) => { const z = BrowserWindow.getAllWindows()[0]; z.unmaximize(); z.setContentSize(1440, 860); dialog.showMessageBox = async () => ({ response: 1 }); });
  /** Regions are locators; their boxes are stored in percent of the picture. Missing ones stop the run. */
  const shot = async (name, regions = {}) => {
    const box = {};
    for (const [k, l] of Object.entries(regions)) {
      const list = Array.isArray(l) ? l : [l]; let r;
      for (const one of list) { const b = await one.first().boundingBox({ timeout: 5000 }).catch(() => null); if (!b) throw new Error(`${lang}/${name}: no ${k}`); r = r ? { x: Math.min(r.x, b.x), y: Math.min(r.y, b.y), r: Math.max(r.r, b.x + b.width), b: Math.max(r.b, b.y + b.height) } : { x: b.x, y: b.y, r: b.x + b.width, b: b.y + b.height }; }
      box[k] = [r.x / 14.4, r.y / 8.6, (r.r - r.x) / 14.4, (r.b - r.y) / 8.6].map((n) => Math.round(n * 100) / 100);
    }
    await w.screenshot({ path: path.join(dir, name + '.png') }); layout[`${lang}/${name}`] = box; console.log(lang, name);
  };
  const L = (s, o) => w.locator(s, o), step = (i) => L('.step').nth(i), label = (n) => L('.scroll label', { hasText: n });
  await w.getByText(x.engine).waitFor({ timeout: 300000 });
  await w.evaluate((n) => { document.querySelector('.recent .dim').textContent = 'C:\\Users\\...\\Documents\\Arduino\\' + n; }, x.proj);
  // ONLY=python takes one picture and keeps all others.
  if (process.env.ONLY !== 'python') {
  await shot('welcome', { open: L('.welcome .btn.main'), start: L('.welcome h3 + .rowx'), recent: L('.recent') });
  await L('.recent').first().click(); await L('.tab.on').waitFor(); await L('.dock .chip').waitFor({ timeout: 30000 }); await L('footer .dot.ok', { hasText: x.ready }).waitFor({ timeout: 90000 });
  await L('.toast').first().waitFor({ state: 'detached', timeout: 15000 }).catch(() => {});
  await step(1).click(); await L('.step.ok').nth(1).waitFor({ timeout: 90000 }); await w.waitForTimeout(1500);
  await shot('main', { project: L('.project'), flow: L('.flow'), board: step(0), build: step(1), upload: step(2), watch: step(3), rail: L('nav'), side: L('aside'), editor: L('.editor'), bottom: L('.bottom'), card: L('.dock'), simulate: L('header .btn'), status: L('footer') });
  await step(0).click(); await L('.picker input').fill('pico'); await w.waitForTimeout(500);
  await shot('picker', { search: L('.picker input'), list: L('.picker .cols .scroll').first(), port: L('.picker .ports') });
  await w.keyboard.press('Escape'); await L('.picker').waitFor({ state: 'detached' });
  // Completion and errors while typing.
  await L('.view-line', { hasText: 'pinMode' }).click(); await w.keyboard.press('End'); await w.keyboard.type('\ndigital'); await L('.suggest-widget .monaco-list-row').first().waitFor({ timeout: 20000 }); await w.waitForTimeout(500);
  await shot('complete', { list: L('.suggest-widget') });
  await w.keyboard.press('Escape'); await w.keyboard.type(`Write(PIN, ${lang === 'tr' ? 'yuksek' : 'high'});`); await tab(x.prob); await L('.prob').first().waitFor({ timeout: 20000 }); await w.waitForTimeout(600);
  await shot('errors', { line: L('.view-line', { hasText: 'digitalWrite' }), list: L('.bottom') });
  for (let i = 0; i < 40 && await L('.dirty').count(); i++) await w.keyboard.press('Control+z').then(() => (i ? undefined : L('.view-line').first().click()));
  await w.keyboard.press('Control+s'); await tab(x.out);
  await nav(x.mem); await L('.share').first().waitFor({ timeout: 30000 });
  await shot('memory', { total: L('aside .meter').first(), ram: L('aside .meter').nth(1), kind: L('.seg'), source: [L('.share').first(), L('.share').last()], symbols: [L('.sym').first(), L('.sym').nth(12)], export: L('aside .phead .btn') });
  await L('header .btn').click(); await L('.ln').nth(8).waitFor({ timeout: 60000 }); await nav(x.lab); await w.waitForTimeout(1500);
  await shot('monitor', { settings: L('.bar2').first(), lines: L('.lines'), send: L('.bar2').last(), live: step(3) });
  await tab(x.plot); await w.waitForTimeout(11000);
  await shot('plotter', { settings: L('.bottom .bar2').first(), canvas: L('.canvas'), table: L('.plot table'), simbar: L('aside .rowx').first(), leds: L('.leds'), analog: [L('aside input[type=range]').first(), L('aside input[type=range]').last()], card: L('.dock .chip') });
  await w.getByRole('button', { name: x.stop }).click(); await nav(x.debug);
  await L('.margin .line-numbers', { hasText: /^16$/ }).click(); await w.getByRole('button', { name: x.startSim }).click(); await L('.stopline').waitFor({ timeout: 90000 });
  for (let i = 0; i < 25; i++) { await w.getByRole('button', { name: x.cont }).click(); await w.waitForTimeout(100); await L('.stopline').waitFor(); }
  await w.waitForTimeout(500);
  await shot('debug', { buttons: L('.dbar'), vars: L('.vars').first(), globals: L('.vars').nth(1), stack: [L('aside .hit').first(), L('aside .hit').nth(1)], line: L('.stopline'), point: L('.bpmark') });
  await L('.dbar button').last().click(); await w.waitForTimeout(500);
  await nav(x.pins); await L('.pin').first().waitFor(); await shot('pins', { search: L('aside input').first(), kinds: L('.legend').first(), list: L('aside .scroll'), used: L('.pin.used').first(), card: L('.dock .chip') });
  await nav(x.boards); await w.waitForTimeout(1200); for (const s of await L('aside details.sec > summary').all()) await s.click(); await w.waitForTimeout(400);
  await shot('boards', { pick: L('aside .btn.main').first(), sections: [L('aside details.sec').first(), L('aside details.sec').last()] });
  await L('.readway').scrollIntoViewIfNeeded(); await w.waitForTimeout(300); await shot('chip', { way: L('.readway'), buttons: L('.readway + .rowx') });
  await nav(lang === 'tr' ? 'Öğren' : 'Learn'); await L('.lesson').nth(1).click(); await L('.lessonpage article').waitFor(); await w.waitForTimeout(800); await shot('learn', { next: L('aside .btn.main').first(), find: L('aside input').first(), page: L('.lessonpage') }); await L('.tab').first().click().catch(() => {}); await w.waitForTimeout(300);
  await nav(x.libs); await L('aside input').first().fill('DHT sensor'); await L('.pkg').first().waitFor({ timeout: 30000 }); await w.waitForTimeout(500);
  await shot('libraries', { search: L('aside input').first(), item: L('.pkg').first(), zip: L('aside .phead .btn') });
  await nav(lang === 'tr' ? 'Örnekler' : 'Examples'); await L('aside input').first().fill('pid'); await L('.exhead').first().click(); await L('.exbody').waitFor(); await w.waitForTimeout(300);
  await shot('examples', { find: L('aside input').first(), mine: L('aside label').first(), about: L('.exbody'), open: L('.exbody .btn.main') });
  await L('aside input').first().fill('');
  await nav(x.settings); await w.waitForTimeout(400);
  // The folders on this picture must not show anybody's computer.
  await w.evaluate(() => { const i = document.querySelectorAll('aside .scroll > label.col input:not([type=number])'); i.forEach((e, n) => { e.value = ['C:\\Users\\...\\AppData\\Local\\Arduino15', 'C:\\Users\\...\\Documents\\Arduino'][n] ?? e.value; }); });
  await shot('settings', { panel: L('aside .scroll') });
  await nav(x.files); await L('.node', { hasText: F + '.cpp' }).click(); await L('.tab.on', { hasText: F + '.cpp' }).waitFor(); await w.getByRole('button', { name: x.split }).click(); await L('.second .view-line').nth(2).waitFor(); await w.waitForTimeout(500);
  await shot('split', { button: w.getByRole('button', { name: x.split }), left: L('.editor').first(), right: L('.second'), choose: L('.second select') });
  await w.getByRole('button', { name: x.split }).click(); await nav(x.search); await L('aside input').first().fill(C); await L('.filehead').nth(1).waitFor(); await L('aside input').nth(1).fill(lang === 'tr' ? 'derece' : 'degrees'); await w.waitForTimeout(400);
  await shot('replace', { find: L('aside input').first(), to: L('aside .nowrap'), file: L('.filehead').first(), hits: L('aside .scroll') });
  await nav('Git'); await w.getByRole('button', { name: x.init }).click(); await L('.gitrow').nth(2).waitFor(); await L('aside textarea').fill(x.msg); await w.getByRole('button', { name: x.commit }).click(); await L('.ask input').first().fill('Ada'); await L('.ask input').nth(1).fill('ada@example.com'); await L('.ask button.main').click(); await L('.commit').waitFor();
  await L('.view-line', { hasText: '22) * 32' }).click(); await w.keyboard.press('End'); for (let i = 0; i < 4; i++) await w.keyboard.press('ArrowLeft'); await w.keyboard.press('Backspace'); await w.keyboard.type('4'); await w.keyboard.press('Control+s'); await L('.gitrow', { hasText: F + '.cpp' }).waitFor({ timeout: 8000 }); await L('.gitrow button.grow').first().click(); await L('.diff .char-insert, .diff .line-insert').first().waitFor(); await L('aside textarea').fill(''); await L('.toast').first().waitFor({ state: 'detached', timeout: 12000 }).catch(() => {}); await w.waitForTimeout(400);
  await shot('git', { message: [L('aside textarea'), L('aside .btn.main')], files: L('.gitrow').first(), undo: L('.gitrow .ib').first(), compare: L('.diff'), log: L('.commit').first() });
  await L('.diff .tabs .ib').click(); const place = path.join(work, lang === 'tr' ? 'OneDrive' : 'OneDrive'); fs.mkdirSync(place, { recursive: true }); await app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, place);
  await L('aside summary').last().click(); await L('aside details').last().locator('.btn').first().click(); await L('.syncrow').first().waitFor({ timeout: 8000 }); await w.evaluate(() => { document.querySelector('aside details:last-of-type .wrap').textContent = 'C:\\Users\\...\\OneDrive'; });
  await shot('sync', { place: L('aside details').last().locator('.rowx').first(), list: [L('.syncrow').first(), L('.syncrow').last()], run: L('aside details').last().locator('.btn.main') }); await L('.tab.on .x').click(); while (await L('.tab').count()) await L('.tab .x').first().click(); await L('.welcome button', { hasText: x.example }).click(); await L('.tab.on', { hasText: '.ino' }).waitFor({ timeout: 10000 }); await w.waitForTimeout(800);
  if (!(await L('.dock .chip').count())) { await step(0).click(); await L('.picker input').fill('arduino uno'); await L('.picker .brow b', { hasText: /^Arduino Uno$/i }).first().click(); await L('.dock .chip').waitFor(); }
  await nav(x.lab); await w.getByRole('button', { name: x.test }).click(); await L('.tres').nth(1).waitFor({ timeout: 90000 }); await nav(x.files); await L('.node', { hasText: 'tests' }).click(); await L('.node').nth(1).click().catch(() => {}); await L('.node', { hasText: '_test' }).last().click().catch(() => {}); await w.waitForTimeout(600); await nav(x.lab); await w.waitForTimeout(500);
  await shot('test', { run: w.getByRole('button', { name: x.test }), result: L('.trun').first(), code: L('.editor') });
  }
  // MicroPython: a small project of its own, running on the simulated Pico.
  const py = path.join(work, lang === 'tr' ? 'Isik' : 'Light'), rom = path.join(process.env.PINMIRA_BOOTROM ?? '', 'rp2040-bootrom-b1.bin'), [lamp, knob] = lang === 'tr' ? ['lamba', 'ayar'] : ['lamp', 'knob']; fs.mkdirSync(py); if (fs.existsSync(rom)) { fs.mkdirSync(path.join(profile, 'chips'), { recursive: true }); fs.copyFileSync(rom, path.join(profile, 'chips', 'rp2040-bootrom-b1.bin')); }
  fs.writeFileSync(path.join(py, 'main.py'), `from machine import ADC, PWM, Pin\nimport time\n\n${lamp} = PWM(Pin(15), freq=1000)\n${knob} = ADC(26)\n\nwhile True:\n    v = ${knob}.read_u16()\n    ${lamp}.duty_u16(v)\n    print("${knob}:", v)\n    time.sleep_ms(300)\n`);
  await app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, py); await L('.project').click(); await L('.tab.on', { hasText: 'main.py' }).waitFor({ timeout: 10000 }); await L('.pyfiles .group').click(); await w.getByRole('button', { name: x.simulate }).first().click(); await tab(x.mon); await L('.ln', { hasText: knob }).nth(4).waitFor({ timeout: 60000 }).catch(async (e) => { await w.screenshot({ path: path.join(work, 'fault.png') }); throw e; }); await L('.toast').first().waitFor({ state: 'detached', timeout: 15000 }).catch(() => {});
  await shot('python', { run: step(1), write: step(2), check: L('.editor').first(), board: L('.pyfiles'), prompt: L('.bottom') });
  await app.close();
}
fs.writeFileSync(layoutFile, 'window.LAYOUT = ' + JSON.stringify(layout) + ';\n');
console.log('done', fs.readdirSync(path.join(out, 'tr')).length, 'pictures per language');
