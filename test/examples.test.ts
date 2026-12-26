import fs from 'node:fs';
import path from 'node:path';
import { expect, it } from 'vitest';
import { adapt, CATEGORIES, fits, fold, parseExample, tooHigh } from '../src/shared/examples';

const dir = path.resolve(import.meta.dirname, '../resources/samples'), ids = fs.readdirSync(dir).filter((f) => f.endsWith('.ex')).map((f) => f.slice(0, -3));
const all = (['tr', 'en'] as const).map((l) => ids.map((id) => parseExample(id, fs.readFileSync(path.join(dir, id + '.ex'), 'utf8'), l)));
it('every example is complete in both languages', () => {
  for (const list of all) {
    expect(new Set(list.map((x) => x.name)).size).toBe(ids.length);
    for (const e of list) {
      expect(e.name, e.id).toMatch(/^[A-Za-z0-9_]{1,40}$/); expect(CATEGORIES, e.id).toContain(e.cat); expect(e.title && e.about && e.try, e.id).toBeTruthy(); expect(!e.parts || e.wiring, e.id).toBeTruthy();
      // Names in code must not have letters a compiler rejects; comments and texts may.
      for (const f of e.files) expect(f.name.endsWith('.py') ? f.text.replace(/"""[\s\S]*?"""|"(\\.|[^"\\\n])*"|'(\\.|[^'\\\n])*'|#.*$/gm, '') : f.text.replace(/\/\/.*$/gm, '').replace(/"(\\.|[^"\\])*"/g, ''), `${e.id} ${f.name}`).not.toMatch(/[^\x00-\x7e]/);
    }
  }
  expect(CATEGORIES.every((c) => all[0].filter((x) => x.cat === c).length >= 3)).toBe(true);
});
it('knows which boards an example is for', () => {
  const uno = { 'build.mcu': 'atmega328p' };
  expect([fits([], 'x:y:z', {}), fits(['avr'], 'arduino:avr:uno', uno), fits(['uno', 'mega'], 'arduino:avr:mega', { 'build.mcu': 'atmega2560' }), fits(['esp8266', 'esp32'], 'arduino:avr:uno', uno), fits(['pico'], 'rp2040:rp2040:rpipico', {}), fits(['leonardo'], 'arduino:avr:uno', uno)]).toEqual([true, true, true, false, true, false]);
});
it('knows the board families', () => {
  const on = (b: string[], fqbn: string, p = {}) => fits(b, fqbn, p);
  expect([on(['stm32'], 'STMicroelectronics:stm32:GenF1'), on(['avr'], 'teensy:avr:teensy41', { 'build.mcu': 'imxrt1062' }), on(['teensy'], 'teensy:avr:teensy41'), on(['pico2'], 'rp2040:rp2040:rpipico', { 'build.chip': 'rp2040' }), on(['pico2'], 'rp2040:rp2040:rpipico2', { 'build.chip': 'rp2350' }), on(['esp32s3'], 'esp32:esp32:esp32', { 'build.mcu': 'esp32' }), on(['renesas_uno'], 'arduino:renesas_uno:minima')]).toEqual([true, false, true, false, true, false, true]);
});
it('searches alike in every language', () => { expect(['PID', 'pid', 'IŞIK', 'ışık', 'İzle'].map(fold)).toEqual(['pid', 'pid', 'işik', 'işik', 'izle']); });
it('fits an example to the board', () => {
  const e = parseExample('x', 'name: A\ntitle: T\ncat: basics\nwiring: + → 5V\n---\nvoid setup() {\n  pinMode(LED_BUILTIN, OUTPUT);\n}\nvoid loop() { int v = analogRead(A0) * 100 / 1023; }\n', 'en');
  expect(tooHigh(e, 'esp32:esp32:esp32', {})).toBe(true); expect(tooHigh(e, 'arduino:avr:uno', { 'build.f_cpu': '16000000L' })).toBe(false); expect(tooHigh(e, 'arduino:avr:pro', { 'build.f_cpu': '8000000L' })).toBe(true); expect(tooHigh(e, 'arduino:renesas_uno:minima', {})).toBe(false); expect(tooHigh({ wiring: 'A → GND' }, 'esp32:esp32:esp32', {})).toBe(false); expect(tooHigh(e, '', undefined)).toBe(false);
  const t = adapt(e, 'en', { high: true, noLed: true, fineAdc: true }).files[0].text; expect(t).toMatch(/^\/\/ CAREFUL/); expect(t).toContain('#define LED_BUILTIN 2'); expect(t).toMatch(/void setup\(\) \{\n {2}analogReadResolution\(10\);/); expect(adapt(e, 'en', {}).files[0].text).toBe(e.files[0].text);
  const two = parseExample('x', 'name: A\ntitle: T\ncat: basics\nwiring: Pins 2-4 → button → GND\n---\nvoid setup() { pinMode(LED_BUILTIN, OUTPUT); }\nvoid loop() {}\n', 'en'); expect(adapt(two, 'en', { noLed: true, led2: true }).files[0].text).toMatch(/CAREFUL: The light[^]*#define LED_BUILTIN 5\n/); expect(adapt(e, 'en', { noLed: true, led2: true }).files[0].text).toContain('#define LED_BUILTIN 2');
  const s = parseExample('x', 'name: A\ntitle: T\ncat: basics\n---\nvoid setup() { Serial.begin(9600); }\nvoid loop() {}\n', 'en'); expect(adapt(s, 'en', { tinyUsb: true }).files[0].text).toContain('#include <Adafruit_TinyUSB.h>'); expect(adapt(e, 'en', { tinyUsb: true }).files[0].text).not.toContain('TinyUSB'); expect([fits(['samd21'], 'arduino:samd:mkrzero', { 'build.mcu': 'cortex-m0plus' }), fits(['samd21'], 'adafruit:samd:adafruit_metro_m4', { 'build.mcu': 'cortex-m4' })]).toEqual([true, false]);
});
