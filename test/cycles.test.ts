// Cycle counts of the data sheet (ATmega328P, instruction set summary) and what the correction costs in speed.
import { expect, it } from 'vitest';
import { binToHex } from '../src/main/readback';
import { Avr } from '../src/shared/avr';
const chip = (...ops: number[]) => { const d = Buffer.alloc(ops.length * 2); ops.forEach((o, i) => d.writeUInt16LE(o, i * 2)); return new Avr(binToHex(d)); };
it('counts SBI and CBI with two cycles, others as before', () => {
  const a = chip(0x9a2d, 0x982d, 0x0000, 0xc000), at: number[] = [], c = (a as unknown as { cpu: { cycles: number } }).cpu; for (let i = 0; i < 4; i++) { const n = c.cycles; a.step(); at.push(c.cycles - n); } expect(at).toEqual([2, 2, 1, 2]);
  const b = chip(0x9a2d, 0x982d, 0xcffd); b.run(1); expect((b as unknown as { cpu: { cycles: number } }).cpu.cycles).toBeGreaterThanOrEqual(16000);
});
it('a wire takes the level of an output to another pin', () => {
  const a = chip(0x9a25, 0x9a2d, 0x982d, 0x9825, 0xcfff), level = () => a.pins()[2]; a.setWires([[13, 2]]);
  a.step(); expect(level()).toMatchObject({ level: false }); a.step(); expect(level()).toMatchObject({ level: true, mode: 'in' }); a.step(); expect(level().level).toBe(false);
  const b = chip(0x9a25, 0x9a2d, 0x0000, 0xcfff); b.step(); b.step(); expect(b.pins()[2].level).toBe(false); b.setWires([[2, 13]]); expect(b.pins()[2].level).toBe(true); b.setWires([]); expect(b.pins()[2].level).toBe(false); b.setWires([[2, 2], [40, 2]]); b.step();
});
it('the EEPROM can be carried over to the next run', () => { const a = chip(0xcfff); expect(a.eepromChange()).toBeUndefined(); (a as unknown as { memory: { writeMemory(a: number, v: number): void } }).memory.writeMemory(5, 42); const d = a.eepromChange()!; expect(d[5]).toBe(42); expect(a.eepromChange()).toBeUndefined(); const b = chip(0xcfff); b.loadEeprom(d); (b as unknown as { memory: { writeMemory(a: number, v: number): void } }).memory.writeMemory(6, 1); expect([...b.eepromChange()!.slice(4, 7)]).toEqual([255, 42, 1]); b.loadEeprom(new Uint8Array(3)); });
it('an interrupt on a low level leaves nothing behind when the button is released while it is switched off', () => {
  const a = chip(0xcfff) as unknown as { cpu: { data: Uint8Array; pendingInterrupts: unknown[]; writeData(a: number, v: number): void }; ports: Record<string, { setPin(n: number, v: boolean): void }> }, c = a.cpu, p = a.ports.D, mask = (v: number) => c.writeData(0x3d, v), waits = () => !!c.pendingInterrupts[2];
  p.setPin(2, true); c.writeData(0x69, 0); mask(1); expect(waits()).toBe(false); p.setPin(2, false); expect(waits()).toBe(true); expect(c.data[0x3c] & 1).toBe(0);
  mask(0); expect(waits()).toBe(false); mask(1); expect(waits()).toBe(true); mask(0); p.setPin(2, true); mask(1); expect(waits()).toBe(false);
  // A falling edge, on the other hand, is remembered.
  c.writeData(0x69, 2); p.setPin(2, false); expect(c.data[0x3c] & 1).toBe(1);
});
it('a wire also follows an input that turns into an output', () => {
  const a = chip(0x0000, 0x9a25, 0x9825, 0xcfff); a.setWires([[13, 2]]); a.setWires([[13, 2]]); const c = (a as unknown as { cpu: { writeData(a: number, v: number): void } }).cpu; c.writeData(0x2b, 4); expect(a.pins()[2].level).toBe(true); a.step(); a.step(); expect(a.pins()[2].level).toBe(false); a.step(); expect(a.pins()[2].level).toBe(true);
});
it('sends nothing before the serial line is switched on', () => {
  const a = chip(0xcfff), c = (a as unknown as { cpu: { writeData(a: number, v: number): void } }).cpu; let n = 0; a.onSerial = () => { n++; }; c.writeData(0xc6, 65); a.run(5); expect(n).toBe(0); c.writeData(0xc4, 8); c.writeData(0xc1, 8); c.writeData(0xc6, 65); a.run(5); expect(n).toBe(1);
});
it('shows almost nothing for a compare value of 0 in fast PWM', () => {
  const duty = (ocr: number, divider: number) => { const a = chip(0xcfff), c = (a as unknown as { cpu: { writeData(a: number, v: number): void } }).cpu; c.writeData(0x2a, 0x20); c.writeData(0x48, ocr); c.writeData(0x44, 0x23); c.writeData(0x45, divider); a.run(20); a.pins(); a.run(100); return a.pins()[5].duty; };
  expect(duty(0, 3)).toBeLessThan(0.01); expect(duty(127, 3)).toBeCloseTo(0.5, 1); expect(duty(255, 3)).toBeGreaterThan(0.99); expect(duty(1, 1)).toBeLessThan(0.02);
});
it('a counter that was just written counts every cycle, whatever the other timers do', () => {
  // ldi r16,0; ldi r17,1; sts 0x81,r17 (Timer 1 at full speed); ldi r18,3; out TCCR0B,r18; sts TCCR2B,r18; loop: sts TCNT1H,r16; sts TCNT1L,r16; 8 x nop; lds r24,TCNT1L; push r24; pop r24; rjmp loop
  const a = chip(0xe000, 0xe011, 0x9310, 0x0081, 0xe023, 0xbd25, 0x9320, 0x00b1, 0x9300, 0x0085, 0x9300, 0x0084, 0, 0, 0, 0, 0, 0, 0, 0, 0x9180, 0x0084, 0x938f, 0x918f, 0xcfee), c = (a as unknown as { cpu: { pc: number; data: Uint8Array } }).cpu, seen = new Set<number>(); c.data[0x5d] = 0xff; c.data[0x5e] = 8;
  for (let i = 0; i < 20000; i++) { a.step(); if (c.pc === 22) seen.add(c.data[24]); } expect([...seen]).toEqual([9]);
});
