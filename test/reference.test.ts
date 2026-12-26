import fs from 'node:fs';
import path from 'node:path';
import { expect, it } from 'vitest';
import { boardOf, keyOf, lookUp, parseReference } from '../src/shared/reference';
const dir = path.resolve(import.meta.dirname, '../resources/reference'), files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith('.ref')).sort() : [], lessons = fs.readdirSync(path.resolve(dir, '../lessons')).map((f) => f.replace(/\.les$/, ''));
const all = (l: 'tr' | 'en') => files.flatMap((f) => parseReference(f, fs.readFileSync(path.join(dir, f), 'utf8'), l));
it('is complete in both languages', () => {
  const tr = all('tr'), en = all('en'), names = tr.map(keyOf); expect(en.map(keyOf)).toEqual(names); expect(names.filter((n, i) => names.indexOf(n) !== i)).toEqual([]);
  for (const e of [...tr, ...en]) { expect(e.about, e.name).toBeTruthy(); expect(e.use.length, e.name).toBeGreaterThan(0); expect(e.code, e.name).not.toMatch(/[^\x00-\x7e]/); for (const s of e.see) expect(names, `${e.name} -> ${s}`).toContain((e.python ? 'py ' : '') + s); if (e.lesson) expect(lessons, e.name).toContain(e.lesson); }
});
it('finds the entry for a word in the code', () => {
  const list = parseReference('x', 'group: G\n---\n# Serial.print\nA\nuse: x\n# String.length\nB\nuse: x\n# digitalWrite\n«T¦E»\nuse: digitalWrite(pin, value)\nparam: pin = «a¦b»\ncode:\nvoid setup() {}\n:end\ntrap: t\nsee: Serial.print\n', 'en');
  expect(lookUp(list, 'print', '  Serial.')?.name).toBe('Serial.print'); expect(lookUp(list, 'print', 'Serial1.')?.name).toBe('Serial.print'); expect(lookUp(list, 'length', 'ad.')?.name).toBe('String.length'); expect(lookUp(list, 'digitalWrite', 'if (x) ')).toMatchObject({ about: 'E', params: [['pin', 'b']], traps: ['t'] }); expect(lookUp(list, 'print')).toBeUndefined();
  expect(() => parseReference('x', 'group: G\n---\n# a\ncode:\nx', 'en')).toThrow(':end');
});
it('knows the objects of a program and the board of an example', () => {
  const list = all('en'), src = 'Servo door;\nString text = "a";\nSoftwareSerial gps(4, 3);\nvoid setup() { door.write(5); }'; if (!list.length) return;
  expect(lookUp(list, 'write', 'door.', src)?.name).toBe('Servo.write'); expect(lookUp(list, 'length', 'text.', src)?.name).toBe('String.length'); expect(lookUp(list, 'available', 'gps.', src)?.name).toBe('Serial.available'); expect(lookUp(list, 'write', 'thing.', 'Thing thing;')).toBeUndefined(); expect(lookUp(list, 'digitalWrite', '  ', src)?.name).toBe('digitalWrite');
  const kinds = list.filter((e) => e.code && !e.python).map((e) => boardOf(e.code)); expect(kinds.filter((k) => k !== 'uno').length).toBeGreaterThan(35); expect(kinds.filter((k) => k === 'uno').length).toBeGreaterThan(290);
});
