import { describe, expect, it } from 'vitest';
import { checkProject, withProfile } from '../src/main/project';
import { sumSections } from '../src/main/size';
import { preprocess } from '../src/shared/pins';
import { TestParser } from '../src/shared/testparser';

const avr = [{ id: 'arduino:avr', version: '1.8.8', url: 'https://downloads.arduino.cc/packages/package_index.json' }];
const servo = [{ name: 'Servo', version: '1.2.2', location: 'LIBRARY_LOCATION_USER', dir: '' }];

describe('sketch.yaml', () => {
  it('creates a valid file from nothing', () => {
    const t = withProfile('', 'default', 'arduino:avr:uno', avr, servo);
    expect(checkProject(t)).toBeUndefined();
    expect(t).toContain('- platform: arduino:avr (1.8.8)');
    expect(t).toContain('- Servo (1.2.2)');
    expect(t).not.toContain('platform_index_url');
  });
  it('keeps comments, other profiles and port settings', () => {
    const old = '# my notes\nprofiles:\n  esp: # keep\n    fqbn: esp32:esp32:esp32\n    platforms:\n      - platform: esp32:esp32 (3.0.0)\n    port_config:\n      baudrate: 9600\n  default:\n    fqbn: a:b:c\n    port: COM5\n';
    const t = withProfile(old, 'default', 'arduino:avr:uno', avr, []);
    for (const part of ['# my notes', '# keep', 'baudrate: 9600', 'port: COM5', 'fqbn: arduino:avr:uno', 'default_profile: default']) expect(t).toContain(part);
    expect(checkProject(t)).toBeUndefined();
  });
  it('adds the package address for other vendors', () => {
    expect(withProfile('', 'x', 'esp32:esp32:esp32', [{ id: 'esp32:esp32', version: '3.0.0', url: 'https://e.io/i.json' }], [])).toContain('platform_index_url: https://e.io/i.json');
  });
  it.each(['profiles:\n  a:\n    fqbn: x:y:z\n    platforms: []\n', 'profiles:\n  a:\n', 'profiles: [1]\n', 'default_profile: none\n', 'a: b: c\n'])('rejects %j before the engine sees it', (t) => expect(checkProject(t)).toBeTruthy());
  it.each(['', 'default_fqbn: arduino:avr:uno\ndefault_port: COM3\n'])('accepts %j', (t) => expect(checkProject(t)).toBeUndefined());
});

it('sums only the sections the core counts', () => {
  const out = 'x.elf  :\nsection  size  addr\n.data  10  1\n.text  900  0\n.bss  7  2\n.comment  50  0\n';
  expect(sumSections(out, '^(?:\\.text|\\.data)\\s+([0-9]+).*')).toBe(910);
  expect(sumSections(out, '^(?:\\.data|\\.bss)\\s+([0-9]+).*')).toBe(17);
  expect(sumSections('', '^x([0-9]+)')).toBeUndefined();
});

it('preprocess picks the right branch', () => {
  const s = '#ifndef G\n#define G\n#if defined(__AVR_ATmega8__) || V > 3\na\n#elif defined(__AVR_ATmega328P__) && !defined(Q)\nb\n#else\nc\n#endif\n#endif\n';
  const pick = (d: string[]) => preprocess(s, d).replace(/#.*\n|\s/g, '');
  expect([pick(['__AVR_atmega8__']), pick(['__AVR_atmega328p__']), pick([])]).toEqual(['a', 'b', 'c']);
});

it('reads results of three test libraries', () => {
  const run = (s: string) => { const p = new TestParser(); s.split('\n').forEach((l) => p.line(l)); return [p.finished, ...p.results.map((r) => `${r.name}:${r.ok}:${r.details.map((d) => d.line)}`)]; };
  expect(run('@T a\n@P a 12\n@T b\n@F 9 x == y -> 1 != 2\n@N b 40\n@E 1 1')).toEqual([true, 'a:true:', 'b:false:9']);
  expect(run('Test ok passed.\nAssertion failed: (3) == (4), file t.ino, line 12.\nTest bad failed.\nTestRunner summary: 1 passed, 1 failed')).toEqual([true, 'ok:true:', 'bad:false:12']);
  expect(run('t.ino:5:test_a:PASS\nt.ino:9:test_b:FAIL: Expected 3 Was 4\n2 Tests 1 Failures 0 Ignored')).toEqual([true, 'test_a:true:', 'test_b:false:9']);
});
