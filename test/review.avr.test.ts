// Debugger and simulator cases an independent review found. Needs PINMIRA_CHIPS with builds of
// fixtures/AvrCases (Uno, "-Og -fno-lto") and fixtures/MegaSerial (Mega), and PINMIRA_AVR_BIN.
import fs from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';
import { simDebugInfo } from '../src/main/dwarf';
import { Avr } from '../src/shared/avr';
import { findUses, type Pin } from '../src/shared/pins';
import { readVar } from '../src/shared/simvar';

const root = process.env.PINMIRA_CHIPS, bin = process.env.PINMIRA_AVR_BIN;
describe.skipIf(!root || !bin)('AVR cases', () => {
  const dir = path.join(root ?? '', 'AvrCases');
  it('reads bit fields, leaves out static members and tells equal names apart', async () => {
    const info = await simDebugInfo(dir, { 'compiler.path': bin! }), a = new Avr(fs.readFileSync(path.join(dir, 'AvrCases.ino.hex'), 'utf8')), of = (n: string) => { const v = info.globals.find((x) => x.name === n); return v && readVar(v, a.cpu.data); };
    a.run(3);
    expect(of('flags')).toBe('{ready = 1, mode = 2, err = 0, level = -3, rest = 700}'); expect(of('led')).toBe('{pin = 9}');
    const last = info.globals.filter((x) => x.name.startsWith('last_ms')).map((x) => [x.name, Number(readVar(x, a.cpu.data))]); expect(last.length).toBe(2); expect(new Set(last.map((x) => x[0])).size).toBe(2);
    const small = last.find((x) => Number(x[1]) < 400), big = last.find((x) => Number(x[1]) >= 500); expect(small && big).toBeTruthy();
  });
  it('counts calls, so a step over ends on the next line of the function', async () => {
    const info = await simDebugInfo(dir, { 'compiler.path': bin! }), a = new Avr(fs.readFileSync(path.join(dir, 'AvrCases.ino.hex'), 'utf8')), mix = info.functions.find((f) => f.name === 'mix')!, own = info.lines.filter((l) => l.file === 'AvrCases.ino');
    a.breakpoints.add(mix.low / 2); expect(a.run(50)).toBe('breakpoint');
    const lines = new Set(own.map((l) => l.address / 2)), start = a.cpu.pc; let depth = 0, n = 0;
    do depth += a.step(); while (!(lines.has(a.cpu.pc) && a.cpu.pc !== start && depth <= 0) && ++n < 1e6);
    expect(a.cpu.pc * 2).toBeGreaterThanOrEqual(mix.low); expect(a.cpu.pc * 2).toBeLessThan(mix.high);
    // From the call in loop(): over the whole of mix() and back at depth zero.
    a.breakpoints.clear(); depth = 0; for (let i = 0; i < 200000; i++) depth += a.step(); expect(Math.abs(depth)).toBeLessThan(12);
  });
  it('Mega: the other serial ports do not stop the program', () => {
    const m = new Avr(fs.readFileSync(path.join(root!, 'MegaSerial/MegaSerial.ino.hex'), 'utf8'), { mcu: 'atmega2560', hz: 16e6, variant: 'mega' }); let zero = '', one = '', three = '';
    m.onSerial = (b) => { zero += String.fromCharCode(b); }; m.onOther = (p, b) => { if (p === 1) one += String.fromCharCode(b); if (p === 3) three += String.fromCharCode(b); };
    m.run(400); expect(zero).toBe('start\r\nend\r\n'); expect(one.trim().length).toBe(100); expect(three).toBe('three\n');
  });
});
it('takes a constant in analogRead as an analog channel', () => {
  const pins: Pin[] = [{ id: '0', chip: 'PD0', names: [], functions: [] }, { id: '4', chip: 'PD4', names: [], functions: [] }, { id: '14', chip: 'PC0', names: ['A0'], functions: [] }, { id: '18', chip: 'PC4', names: ['A4'], functions: [] }] as Pin[];
  expect(findUses([{ name: 'a.ino', text: 'const int pot = 0;\n#define SES 4\nvoid loop() { analogRead(pot); analogRead(SES); analogRead(A0); digitalRead(4); }' }], pins).map((u) => u.pin)).toEqual(['14', '18', '4']);
});
