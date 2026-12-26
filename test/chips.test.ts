// Runs real programs on the simulated chips. Needs PINMIRA_CHIPS: a folder with the builds of
// fixtures/MegaPins (arduino:avr:mega) and fixtures/PicoPins (rp2040:rp2040:rpipico).
import fs from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';
import { bootrom } from '../src/main/bootrom';
import { simDebugInfo } from '../src/main/dwarf';
import { Avr, loadHex } from '../src/shared/avr';
import { chipFor, type Chip } from '../src/shared/chip';
import { Pico } from '../src/shared/pico';
import { unwind } from '../src/shared/simvar';

it('picks the simulated chip from the board properties', () => {
  expect(chipFor({ 'build.mcu': 'atmega328p', 'build.f_cpu': '8000000L', 'build.variant': 'eightanaloginputs' })).toEqual({ kind: 'avr', mcu: 'atmega328p', hz: 8e6, variant: 'eightanaloginputs' });
  expect(chipFor({ 'build.mcu': 'atmega2560', 'build.f_cpu': '16000000L' })?.mcu).toBe('atmega2560');
  expect(chipFor({ 'build.chip': 'rp2040', 'build.board': 'RASPBERRY_PI_PICO' })?.kind).toBe('pico');
  expect(chipFor({ 'build.chip': 'rp2040', 'build.board': 'RASPBERRY_PI_PICO_W' })).toBeUndefined();
  expect(chipFor({ 'build.mcu': 'atmega32u4' })).toBeUndefined();
});

const root = process.env.PINMIRA_CHIPS ?? '';
const rom = () => bootrom(path.join(root, 'rom'), (u, i) => fetch(u, i));
const lines = (c: Chip) => { let s = ''; c.onSerial = (b) => { s += String.fromCharCode(b); }; return () => s.trim().split(/\r?\n/).at(-1); };
describe.skipIf(!root)('simulated chips', () => {
  it('Mega: ports, timers, interrupts, 16 analog inputs, EEPROM and serial', () => {
    const m = new Avr(fs.readFileSync(path.join(root, 'MegaPins/MegaPins.ino.hex'), 'utf8'), { mcu: 'atmega2560', hz: 16e6, variant: 'mega' });
    const last = lines(m);
    m.setAnalog(0, 1); m.setAnalog(15, 4); m.run(100); m.pins(); m.run(200);
    expect(last()).toMatch(/^204 819 0 42 0$/);
    const p = m.pins(), pin = (n: string) => p.find((x) => x.name === n)!;
    expect(p.length).toBe(70);
    expect(pin('D22')).toMatchObject({ mode: 'out', level: true });
    expect([pin('D44').duty, pin('D6').duty, pin('D4').duty].map((d) => Math.round(d * 100))).toEqual([25, 75, 50]);
    m.setPin(2, true); m.run(1); m.setPin(21, true); m.send(Uint8Array.from([65])); m.run(40);
    expect(last()).toMatch(/^204 819 2 42 /);
  });
  it('Pico: USB serial, analog, pull-up, LED and PWM, faster than real time', async () => {
    const m = new Pico(fs.readFileSync(path.join(root, 'PicoPins/PicoPins.ino.uf2')), await rom()), last = lines(m), t = performance.now();
    m.setAnalog(0, 1.65); m.run(1500); m.pins(); m.run(500);
    expect(performance.now() - t).toBeLessThan(6000);
    expect(last()).toMatch(/^51[12] 1 0$/);
    const p = m.pins(), pin = (n: string) => p.find((x) => x.name === n)!;
    expect(pin('GP25')).toMatchObject({ mode: 'out', level: true });
    expect(pin('GP5')).toMatchObject({ mode: 'pullup' });
    expect(Math.round(pin('GP2').duty * 100)).toBe(25);
    m.setPin(5, false); m.run(100);
    expect(last()).toMatch(/^51[12] 0 0$/);
  });
});

// Also needs PINMIRA_AVR_BIN, the folder of avr-objdump, and builds of fixtures/AvrLocals with
// "-Og -fno-lto" for the Uno (AvrLocals) and the Mega (AvrLocalsMega).
const bin = process.env.PINMIRA_AVR_BIN;
describe.skipIf(!root || !bin).each([['AvrLocals', 'atmega328p'], ['AvrLocalsMega', 'atmega2560']])('source-level debugging: %s', (build, mcu) => {
  it('shows local variables of every function on the stack', async () => {
    const dir = path.join(root, build), hex = fs.readFileSync(path.join(dir, 'AvrLocals.ino.hex'), 'utf8');
    const info = await simDebugInfo(dir, { 'compiler.path': bin! }), chip = new Avr(hex, { mcu, hz: 16e6, variant: '' }), flash = loadHex(hex, 262144).subarray(0, mcu === 'atmega2560' ? 262144 : 32768);
    const line = Math.min(...info.lines.filter((l) => l.file === 'AvrLocals.ino' && l.line === 5).map((l) => l.address));
    chip.breakpoints.add(line / 2);
    const stop = () => { chip.step(); expect(chip.run(500)).toBe('breakpoint'); return unwind(info.functions, flash, { pc: chip.cpu.pc * 2, sp: chip.cpu.SP, memory: chip.cpu.data }); };
    stop(); stop();
    const s = stop(), of = (n: number) => Object.fromEntries(s[n].locals.map((v) => [v.name, v.value]));
    expect(s.map((f) => f.name)).toEqual(['scale', 'readAll', 'loop', 'main']);
    expect(of(0)).toMatchObject({ value: '2', factor: '3', result: '6' });
    expect(of(1)).toMatchObject({ i: '2', sum: '3', count: '4' });
    const back = info.lines.filter((l) => l.file === 'AvrLocals.ino' && l.address <= s[1].pc).sort((a, b) => b.address - a.address)[0];
    expect(back.line).toBe(13);
  });
});
