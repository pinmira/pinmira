import { describe, expect, it } from 'vitest';
import { avrFlags, readableFlags, readGenerated, splitArgs } from '../src/main/codedb';
import { lint } from '../src/shared/lint';

const codes = (text: string) => lint([{ file: 'a.ino', text }]).map((x) => `${x.code}:${x.name}:${x.line}`);

describe('microcontroller checks', () => {
  it('finds a shared variable without volatile, delay and Serial in an interrupt', () => {
    expect(codes('int count = 0;\nvoid onPulse() {\n  count++;\n  delay(5);\n  Serial.println(count);\n}\nvoid setup() { attachInterrupt(digitalPinToInterrupt(2), onPulse, RISING); }\nvoid loop() { if (count > 3) {} }\n').sort())
      .toEqual(['isr-delay:delay:4', 'isr-serial:Serial:5', 'isr-volatile:count:1']);
  });
  it('is quiet when the code is right', () => {
    expect(codes('volatile int count = 0;\nint other = 0; // count++ in ISR\nvoid onPulse() { count++; }\nISR(TIMER1_COMPA_vect) { count = 0; }\nvoid setup() { attachInterrupt(0, onPulse, RISING); Serial.println("delay(5)"); }\nvoid loop() { other = count; unsigned long t = millis(); if (millis() - t > 10) delay(1); }\n')).toEqual([]);
  });
  it('is quiet for a local variable with the same name as a global', () => {
    expect(codes('int n = 0;\nISR(TIMER1_OVF_vect) { int n = 0; n++; }\nvoid setup() {}\nvoid loop() { n = 1; }\n')).toEqual([]);
  });
  it('finds millis stored in 16 bits and a comparison that breaks at overflow', () => {
    expect(codes('unsigned long last;\nvoid setup() {}\nvoid loop() {\n  int now = millis();\n  if (millis() > last + 1000) last = millis();\n}\n')).toEqual(['millis-type:now:4', 'millis-overflow:last:5']);
  });
  it('finds a String that grows in loop', () => {
    expect(codes('String line;\nint total;\nvoid setup() {}\nvoid loop() {\n  line += "x";\n  total += 1;\n}\n')).toEqual(['string-loop:line:5']);
  });
});

describe('compile database', () => {
  it('splits response files with quotes and escapes', () => {
    expect(splitArgs('-DA="x y" \'-DB=1 2\'\n-DC=\\"q\\"  -DD')).toEqual(['-DA=x y', '-DB=1 2', '-DC="q"', '-DD']);
  });
  it('keeps only flags that clang can read', () => {
    expect(readableFlags(['-c', '-Os', '-flto', '-mlongcalls', '-DF=1', '-I', 'C:/inc', '-iprefix', 'C:/p/', '-iwithprefixbefore', 'a', '-std=gnu++23', '-mcpu=cortex-m0plus', '-o', 'x.o'], 'arm-none-eabi'))
      .toEqual(['-DF=1', '-IC:/inc', '-IC:/p/a', '-std=gnu++2b', '-mcpu=cortex-m0plus']);
  });
  it('replaces an AVR chip that clang may not know', () => {
    expect(avrFlags(['__AVR_ARCH__=103', '__AVR_ATmega4809__=1'])).toEqual(['-mmcu=attiny1614', '-U__AVR_ATtiny1614__', '-Wno-macro-redefined', '-Wno-builtin-macro-redefined', '-D__AVR_ARCH__=103', '-D__AVR_ATmega4809__=1']);
    expect(avrFlags(['__AVR_ARCH__=5'])[1]).toBe('-U__AVR_ATmega328P__');
    expect(avrFlags([])).toEqual([]);
  });
  it('reads tab order and prototypes, and leaves out ones that need a sketch type', () => {
    const g = readGenerated(['#include <Arduino.h>', '#line 1 "D:\\\\x\\\\A.ino"', 'struct P { int a; };', '#line 3 "D:\\\\x\\\\A.ino"', 'void setup();', '#line 6 "D:\\\\x\\\\A.ino"', 'int use(P p);', '#line 3 "D:\\\\x\\\\A.ino"', 'void setup() {', '}', '#line 1 "D:\\\\x\\\\B.ino"', 'int use(P p) { return p.a; }'].join('\n'));
    expect(g).toEqual({ tabs: ['D:\\x\\A.ino', 'D:\\x\\B.ino'], prototypes: ['void setup();'], skipped: ['use'] });
  });
});
