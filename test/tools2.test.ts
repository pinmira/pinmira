import crypto from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { addPackage, packages } from '../src/main/mip';
import { life } from '../src/shared/battery';
import { addPin, dedent, freeName, goodName } from '../src/shared/pincode';

describe('battery life', () => {
  it('follows the mean current', () => {
    // 20 mA for 1 s, 0.01 mA for 599 s: 25.99 mAs in 600 s = 0.043317 mA. 2000 mAh at 80 % = 1600 mAh.
    const r = life({ capacity: 2000, usable: 80, loss: 0, phases: [{ name: 'on', current: 20, seconds: 1 }, { name: 'sleep', current: 0.01, seconds: 599 }] })!;
    expect(r.average).toBeCloseTo(0.0433167, 6); expect(r.hours).toBeCloseTo(1600 / 0.0433167, -1); expect(r.shares[0]).toBeCloseTo(20 / 25.99, 4); expect(r.shares.reduce((a, b) => a + b)).toBeCloseTo(1, 9);
  });
  it('counts what the cell loses by itself', () => {
    const b = { capacity: 1000, usable: 100, loss: 3, phases: [{ name: 'x', current: 0.05, seconds: 1 }] }, r = life(b)!, s = -Math.log(0.97) / 730; let q = 1000, h = 0; for (; q > 0; h += 0.5) q -= (0.05 + s * q) * 0.5; // The same, step by step.
    expect(r.hours / h).toBeCloseTo(1, 3); expect(r.hours).toBeLessThan(20000); expect(r.shares[1]).toBeGreaterThan(0.1);
  });
  it('gives nothing for numbers without sense', () => { for (const x of [{ capacity: 0 }, { usable: 101 }, { loss: 100 }, { phases: [] }, { phases: [{ name: '', current: -1, seconds: 1 }] }, { phases: [{ name: '', current: NaN, seconds: 1 }] }]) expect(life({ capacity: 1, usable: 100, loss: 0, phases: [{ name: '', current: 1, seconds: 1 }], ...x })).toBeUndefined(); });
});

describe('code from the pin map', () => {
  const c = (text: string, role: 'out' | 'button' | 'analog' | 'pwm' | 'in' = 'out', pin = '13', name = 'LED_PIN') => addPin(text, { pin, name, role, python: false }), p = (text: string, role: 'out' | 'button' | 'analog' | 'pwm' = 'out', pin = '15', name = 'led') => addPin(text, { pin, name, role, python: true });
  it('puts name and mode where they belong in C++', () => {
    expect(c('void setup() {\n}\n\nvoid loop() {\n}\n').text).toBe('const int LED_PIN = 13;\n\nvoid setup() {\n  pinMode(LED_PIN, OUTPUT);\n}\n\nvoid loop() {\n}\n');
    const r = c('// Lamp\n#include <Wire.h>\n\nconst int A = 2;  // x\nint n = 0;\n\nvoid setup() {\n  Serial.begin(9600);\n}\n', 'button', '7', 'KEY'); expect(r.text).toBe('// Lamp\n#include <Wire.h>\n\nconst int A = 2;  // x\nconst int KEY = 7;\n\nint n = 0;\n\nvoid setup() {\n  pinMode(KEY, INPUT_PULLUP);\n  Serial.begin(9600);\n}\n'); expect(r.line).toBe(5); expect(r.text.split('\n')[r.line - 1]).toBe('const int KEY = 7;');
    expect(c('#include <Wire.h>\nvoid setup() {}\nvoid loop() {}').text).toBe('#include <Wire.h>\n\nconst int LED_PIN = 13;\n\nvoid setup() {\n  pinMode(LED_PIN, OUTPUT);\n}\nvoid loop() {}');
    expect(c('void setup() { Serial.begin(9600); }').text).toBe('const int LED_PIN = 13;\n\nvoid setup() {\n  pinMode(LED_PIN, OUTPUT);\n  Serial.begin(9600); }');
    expect(c('// void setup() {\nvoid setup()\n{\n}\n').text).toContain('void setup()\n{\n  pinMode(LED_PIN, OUTPUT);\n}'); expect(c('').text).toBe('const int LED_PIN = 13;\n\nvoid setup() {\n  pinMode(LED_PIN, OUTPUT);\n}\n');
    expect(c('void setup() {\n}\n', 'analog', 'A0', 'KNOB')).toMatchObject({ text: 'const int KNOB = A0;\n\nvoid setup() {\n}\n', use: 'int value = analogRead(KNOB);' });
    expect(c('void f() {\n  const int X = 1;\n}\nvoid setup() {\n}\n').text.startsWith('const int LED_PIN = 13;\n\nvoid f()')).toBe(true);
    expect(c('void setup() {\r\n  int a;\r\n}\r\n').text).toContain('  pinMode(LED_PIN, OUTPUT);\r\n  int a;');
  });
  it('does the same for Python', () => {
    expect(p('import time\n\nwhile True:\n    pass\n').text).toBe('from machine import Pin\nimport time\n\nled = Pin(15, Pin.OUT)\n\nwhile True:\n    pass\n');
    const r = p('"""Doc"""\nfrom machine import Pin  # pins\nimport time\n\nbutton = Pin(14, Pin.IN)\n\nwhile True:\n    pass\n', 'pwm', '16', 'lamp'); expect(r.text).toBe('"""Doc"""\nfrom machine import Pin, PWM  # pins\nimport time\n\nbutton = Pin(14, Pin.IN)\nlamp = PWM(Pin(16), freq=1000)\n\nwhile True:\n    pass\n'); expect(r.text.split('\n')[r.line - 1]).toMatch(/^lamp/);
    expect(p('').text).toBe('from machine import Pin\n\nled = Pin(15, Pin.OUT)\n'); expect(p('from machine import *\nprint(1)\n', 'analog', 'A0', 'knob').text).toBe('from machine import *\n\nknob = ADC(Pin("A0"))\n\nprint(1)\n');
  });
  it('finds names that are free', () => { expect(freeName('int LED_PIN = 3;', 'out', false)).toBe('LED_PIN2'); expect(freeName('// LED_PIN', 'out', false)).toBe('LED_PIN'); expect(goodName('', '2x', false)).toBe(false); expect(goodName('', 'int', false)).toBe(false); expect(goodName('x = 1', 'x', true)).toBe(false); expect(goodName('', 'sıcak', false)).toBe(false); });
  it('takes away the space a selection has in common', () => { expect(dedent('    a = 1\n\n    if a:\n        b()\n')).toBe('a = 1\n\nif a:\n    b()\n'); expect(dedent('x')).toBe('x\n'); });
});

describe('MicroPython packages', () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mip-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
  const sum = (s: string) => crypto.createHash('sha256').update(s).digest('hex').slice(0, 8), web: Record<string, string> = {};
  const get = async (u: string) => { const b = web[u.replace('https://micropython.org/pi/v2/', '')]; return new Response(b ?? '', { status: b === undefined ? 404 : 200 }); }, file = (s: string) => { web[`file/${sum(s).slice(0, 2)}/${sum(s)}`] = s; return sum(s); };
  web['index.json'] = JSON.stringify({ v: 2, packages: [{ name: 'b', version: '1', description: 'B', path: 'x', versions: { py: ['1'] } }, { name: 'pc', path: 'unix-ffi/pc', versions: { py: ['1'] } }, { name: 'a', version: '2', path: 'x', versions: { py: ['2'] } }] });
  web['package/py/a/latest.json'] = JSON.stringify({ v: 1, version: '2', hashes: [['a/__init__.py', file('A = 1\n')]], deps: [['b', 'latest']] }); web['package/py/b/latest.json'] = JSON.stringify({ v: 1, version: '1', hashes: [['b.py', file('B = 1\n')]], deps: [['a', 'latest']] });
  it('lists them and brings one with what it needs', async () => { expect((await packages(get)).map((x) => x.name)).toEqual(['a', 'b']); expect(await addPackage(get, tmp, 'a')).toEqual({ version: '2', files: ['lib/a/__init__.py', 'lib/b.py'] }); expect(fs.readFileSync(path.join(tmp, 'lib/b.py'), 'utf8')).toBe('B = 1\n'); });
  it('writes nothing when something is wrong', async () => {
    const d = path.join(tmp, 'x'); web['package/py/evil/latest.json'] = JSON.stringify({ version: '1', hashes: [['../../evil.py', file('E')]] }); await expect(addPackage(get, d, 'evil')).rejects.toThrow('PACKAGE_BAD');
    web['package/py/cut/latest.json'] = JSON.stringify({ version: '1', hashes: [['ok.py', file('ok')], ['c.py', 'deadbeef']] }); web['file/de/deadbeef'] = 'other'; await expect(addPackage(get, d, 'cut')).rejects.toThrow('PACKAGE_BAD'); await expect(addPackage(get, d, 'none')).rejects.toThrow('PACKAGE_NET'); await expect(addPackage(get, d, '../x')).rejects.toThrow('PACKAGE_BAD'); expect(fs.existsSync(d)).toBe(false);
  });
});
it.skipIf(!process.env.PINMIRA_ONLINE)('works with the real index', async () => { const d = fs.mkdtempSync(path.join(os.tmpdir(), 'mipweb-')); expect((await packages(fetch)).length).toBeGreaterThan(80); const r = await addPackage(fetch, d, 'umqtt.robust'); expect(r.files).toContain('lib/umqtt/simple.py'); console.log(r); fs.rmSync(d, { recursive: true, force: true }); }, 60000);
