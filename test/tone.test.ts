import { expect, it } from 'vitest';
import { isFault, parts } from '../src/shared/tone';
it('marks faults only', () => {
  for (const l of ['avrdude: stk500_getsync() attempt 1 of 10: not in sync: resp=0x00', 'Sketch.ino:3:5: error: expected ;', 'Error: open failed', 'ser_open(): can\'t open device "COM5": Access is denied.', 'undefined reference to `setup\'']) expect(isFault(l), l).toBe(true);
  for (const l of ['Reading | ################ | 100% 3.61s', 'avrdude: device signature = 0x1e950f (probably m328p)', 'avrdude: writing output file "a.hex"', '0 errors', 'Hard resetting via RTS pin...', 'Info : clock speed 1000 kHz']) expect(isFault(l), l).toBe(false);
  const t = 'Reading\nError: open failed\nbye'; expect(parts(t, true)).toEqual([{ text: 'Reading\n', error: false }, { text: 'Error: open failed\n', error: true }, { text: 'bye', error: false }]); expect(parts(t, true).map((x) => x.text).join('')).toBe(t); expect(parts('error', false)).toEqual([{ text: 'error', error: false }]);
});
