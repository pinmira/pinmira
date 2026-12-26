import fs from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';
import { readPins } from '../src/main/pinfiles';
import { conflicts, findUses, parsePins } from '../src/shared/pins';

const root = process.env.PINMIRA_PACKAGES ?? ''; // The "packages" folder of installed board packages.
function variant(p: string, defines: string[] = []) {
  if (!root) return undefined;
  const [head, tail] = p.split('*'), dir = path.join(root, head), v = fs.existsSync(dir) ? fs.readdirSync(dir)[0] : '';
  const full = path.join(dir, v, tail);
  return fs.existsSync(full) ? parsePins(fs.readdirSync(full).filter((f) => /\.(h|c|cpp)$/.test(f)).map((f) => ({ name: f, text: fs.readFileSync(path.join(full, f), 'latin1') })), defines) : undefined;
}
const uno = variant('arduino/hardware/avr/*/variants/standard', ['__AVR_ATMEGA328P__']);

describe.skipIf(!uno)('Uno', () => {
  const pin = (id: string) => uno!.find((p) => p.id === id)!;
  it('has the 20 pins of the board with their chip pins', () => {
    expect(uno!.length).toBe(20);
    expect([pin('0').chip, pin('13').chip, pin('8').chip, pin('14').chip, pin('19').chip]).toEqual(['PD0', 'PB5', 'PB0', 'PC0', 'PC5']);
  });
  it('knows PWM, I2C, SPI, LED and analog pins', () => {
    expect(uno!.filter((p) => p.functions.includes('PWM')).map((p) => p.id)).toEqual(['3', '5', '6', '9', '10', '11']);
    expect(pin('18').names).toEqual(expect.arrayContaining(['SDA', 'A4']));
    expect(pin('13').functions).toEqual(expect.arrayContaining(['SPI', 'LED']));
  });
  it('follows constants in the project and reports a bus conflict', () => {
    const uses = findUses([{ name: 'a.ino', text: '#include <Wire.h>\nconst int led = 9;\n#define BTN A4\nvoid setup(){\n Wire.begin(); // pinMode(3, OUTPUT)\n pinMode(led, OUTPUT); pinMode(BTN, INPUT);\n analogRead(0);\n}' }], uno!);
    expect(uses.map((u) => `${u.pin}:${u.as}`).sort()).toEqual(['14:analogRead', '18:I2C (Wire)', '18:pinMode', '19:I2C (Wire)', '9:pinMode']);
    expect([...conflicts(uses).keys()]).toEqual(['18']);
  });
});
it.skipIf(!uno)('Nano: takes the pins of the Uno and adds A6 and A7', () => {
  const base = path.join(root, 'arduino/hardware/avr'), dir = path.join(base, fs.readdirSync(base)[0], 'variants/eightanaloginputs'), { pins, uses } = readPins({ 'build.variant.path': dir, 'build.mcu': 'atmega328p' });
  expect(pins.length).toBe(22); expect(pins.find((x) => x.names.includes('A7'))).toMatchObject({ id: '21', functions: ['ADC'] }); expect(pins.find((x) => x.id === '13')!.functions).toContain('LED'); expect(uses).toEqual([]);
});
const pico = variant('rp2040/hardware/rp2040/*/variants/rpipico2');
it.skipIf(!pico)('Pico 2 default bus pins', () => {
  const p = (id: string) => pico!.find((x) => x.id === id)!;
  expect(p('4').functions).toContain('I2C'); expect(p('18').functions).toContain('SPI'); expect(p('25').functions).toContain('LED');
});
const f4 = variant('STMicroelectronics/hardware/stm32/*/variants/STM32F1xx/F103C8T_F103CB(T-U)');
it.skipIf(!f4)('Blue Pill pins and functions', () => {
  const p = f4!.find((x) => x.id === 'PA9');
  expect(p?.functions.join()).toMatch(/USART1_TX/);
  expect(f4!.find((x) => x.id === 'PB6')?.functions.join()).toMatch(/I2C1_SCL/);
});
