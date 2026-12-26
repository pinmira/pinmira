// BOARD=esp32 ALL=1 LANGS=en: only this board (part of its FQBN, such as stm32, samd, megaavr), and every example that does not name its boards.
// Builds every built-in example in both languages for a board it is made for, and runs those for the
// Uno in the simulator. Needs the packages arduino:avr, esp8266, rp2040 and, with ESP32=1, esp32.
// Usage: PINMIRA_E2E=<folder> [ESP32=1] node examples.mjs [parts of ids, separated by commas]
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { build } from 'vite';
import { runPico } from './pico-run.mjs';
const app = path.resolve(import.meta.dirname, '../..'), root = process.env.PINMIRA_E2E, only = process.argv[2] ?? '';
if (!root) { console.error('Set PINMIRA_E2E.'); process.exit(2); }
const work = path.join(root, 'work', 'examples'), js = path.join(work, 'js-' + process.pid), user = path.join(root, 'work', 'examples-user'); fs.mkdirSync(user, { recursive: true });
await build({ root: app, logLevel: 'error', configFile: false, build: { outDir: js, emptyOutDir: true, lib: { entry: { examples: path.join(app, 'src/shared/examples.ts'), avr: path.join(app, 'src/shared/avr.ts') }, formats: ['es'] } } });
const load = async (n) => import('file:///' + path.join(js, fs.readdirSync(js).find((f) => f.startsWith(n))).replace(/\\/g, '/'));
const { adapt, parseExample } = await load('examples'), { Avr } = await load('avr');
const env = { ...process.env, ARDUINO_DIRECTORIES_DATA: path.join(root, 'data'), ARDUINO_DIRECTORIES_USER: user }, cli = (args) => new Promise((ok) => execFile(path.join(app, 'resources/bin/arduino-cli.exe'), args, { env, maxBuffer: 1e8 }, (e, out, err) => ok({ ok: !e, text: out + err })));
const have = new Set(); // Libraries are installed when the first example asks for them.
const need = async (list) => { for (const l of list.split(',').map((x) => x.trim()).filter(Boolean)) if (!have.has(l)) { have.add(l); if (!fs.existsSync(path.join(user, 'libraries', l.replace(/ /g, '_')))) { const r = await cli(['lib', 'install', l]); if (!r.ok) console.log('FAIL library', l, r.text.slice(-200)); } } };
const FQBN = { avr: 'arduino:avr:uno', uno: 'arduino:avr:uno', mega: 'arduino:avr:mega', esp8266: 'esp8266:esp8266:nodemcuv2', esp32: 'esp32:esp32:esp32', pico: 'rp2040:rp2040:rpipico', leonardo: 'arduino:avr:leonardo',
  stm32: 'STMicroelectronics:stm32:GenF1:pnum=BLUEPILL_F103C8', samd: 'arduino:samd:nano_33_iot', megaavr: 'arduino:megaavr:nona4809', renesas_uno: 'arduino:renesas_uno:unor4wifi', nrf52: 'adafruit:nrf52:feather52840', samd21: 'arduino:samd:nano_33_iot', ch32v: 'WCH:ch32v:CH32V20x_EVT:pnum=CH32V203C8', esp32s3: 'esp32:esp32:esp32s3', esp32c3: 'esp32:esp32:esp32c3', pico2: 'rp2040:rp2040:rpipico2', teensy: 'teensy:avr:teensy41' };
let failed = 0, n = 0;
for (const f of fs.readdirSync(path.join(app, 'resources/samples')).filter((x) => x.endsWith('.ex')).sort()) {
  const id = f.slice(0, -3); if (!only.split(',').some((x) => id.startsWith(x.trim()))) continue;
  for (const lang of (process.env.LANGS ?? 'tr,en').split(',')) {
    const e = parseExample(id, fs.readFileSync(path.join(app, 'resources/samples', f), 'utf8'), lang), dir = path.join(work, 'sketch-' + process.pid, 'Ornek'); // One place for all: the engine then builds the core of each board only once.
    if (e.python) { // MicroPython: the simulated Pico runs it, unless it is made for other boards only. "Sayi" and a press come from outside.
      if (e.boards.length && !e.boards.includes('pico')) { if (lang === 'en') console.log('--  ', id, 'python for', e.boards.join(', ')); continue; } n++;
      const r = await runPico(Object.fromEntries(e.files.map((x) => [x.name, x.text])), { seconds: 6, say: '5\r', play: (set, t) => { for (const g of [14, 13]) set('GP' + g, Math.floor(t * 2) % 2 === 0); set('A0', Math.min(3.3, t * 0.6)); } }), ok = !r.error && (r.text.trim() || r.on.length);
      if (!ok) { failed++; console.log('FAIL', id, lang, 'python', r.error.replace(/\s+/g, ' ').slice(-300) || 'NOTHING'); } else if (lang === 'en') console.log('OK  ', id, 'python', r.text.replace(/\r?\n/g, ' | ').slice(0, 160), r.on.join(' ')); continue;
    }
    await need(e.lib);
    // Every board family once: the first in Turkish, all in English.
    const boards = [...new Set((e.boards.length ? e.boards : process.env.ALL ? ['uno', 'mega', 'esp32', 'esp8266', 'pico', ...(process.env.BOARD ? ['stm32', 'samd', 'megaavr', 'renesas_uno', 'nrf52', 'ch32v'] : [])] : ['uno']).map((b) => FQBN[b]).filter(Boolean))].filter((b) => (process.env.BOARD ? b.includes(process.env.BOARD) : /^(arduino:avr|esp8266|rp2040):/.test(b) || (process.env.ESP32 && b.startsWith('esp32')))), list = lang === 'tr' ? boards.slice(0, 1) : boards;
    for (const b of list) {
      const esp = b.startsWith('esp32:'), mine = adapt(e, lang, { noLed: esp, fineAdc: esp, high: esp, tinyUsb: b.includes(':nrf52:'), led2: esp || b.startsWith('esp8266:') }); fs.rmSync(dir, { recursive: true, force: true }); mine.files.forEach((x, i) => { const p = path.join(dir, i ? x.name : 'Ornek.ino'); fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, x.text); });
      const out = path.join(work, 'build', `${b.split(':')[2]}-${process.pid}`), r = await cli(['compile', '-b', b, '--warnings', 'all', '--build-path', out, dir]), own = r.text.split('\n').filter((x) => /[\\/](Ornek|sketch)[\\/]/.test(x) && /warning:|error:/.test(x)); n++;
      let note = '';
      if (r.ok && b.endsWith(':uno')) { const a = new Avr(fs.readFileSync(path.join(out, 'Ornek.ino.hex'), 'utf8')); let s = ''; a.onSerial = (c) => { s += String.fromCharCode(c); }; const active = new Set(), look = () => a.pins().forEach((p) => { if (p.mode === 'out' && p.duty > 0) active.add(p.name); }); a.setAnalog(0, 2.5); a.run(200); for (const [i, c] of [...'o\nled 1\nadd 12 30\ntopla 12 30\n+-ad=Ayse\n200\n'].entries()) { if (i % 9 === 0) a.run(120); a.send(new TextEncoder().encode(c)); a.run(3); }
        // Somebody turns the knob, presses the button (short, twice, long) and moves the encoder.
        a.setPin(2, true); a.setPin(3, true); a.run(60); for (const [p, on, ms] of [[2, 0, 80], [2, 1, 700], [2, 0, 80], [2, 1, 100], [2, 0, 80], [2, 1, 500], [2, 0, 900], [2, 1, 300], [2, 0, 5], [3, 0, 5], [2, 1, 5], [3, 1, 50], [2, 0, 5], [3, 0, 5], [2, 1, 5], [3, 1, 50]]) { a.setPin(p, !!on); a.run(ms); look(); } a.setAnalog(0, 1); a.run(2000); a.setAnalog(0, 4.5); a.run(2500); look(); a.run(1500); look(); if (id === '06-04-keypad') for (const key of [[2, 6], [5, 9]]) { a.setWires([key]); a.run(200); a.setWires([]); a.run(200); } const high = active.size; note = Buffer.from(s, 'latin1').toString('utf8').replace(/\r?\n/g, ' | ').slice(0, 110) + (high ? ` [${high} pins active]` : ''); if (!s && !high) note += ' NOTHING HAPPENS'; }
      if (!r.ok || own.length || note.includes('NOTHING')) { failed++; console.log('FAIL', id, lang, b, own.slice(0, 3).join(' ; ').slice(0, 500) || (r.ok ? '' : (r.text.match(/.*error.*/gi) ?? []).slice(0, 3).join(' ; ').slice(0, 400) || r.text.slice(-300)), note); } else if (lang === 'en') console.log('OK  ', id, b.split(':')[2], note);
    }
  }
}
for (const d of [js, path.join(work, 'sketch-' + process.pid), ...fs.readdirSync(path.join(work, 'build')).filter((x) => x.endsWith('-' + process.pid)).map((x) => path.join(work, 'build', x))]) fs.rmSync(d, { recursive: true, force: true });
console.log(`${n} builds, ${failed} with problems`); process.exit(failed ? 1 : 0);
