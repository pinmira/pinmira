import { describe, expect, it } from 'vitest';
import { lineHex, lineText, MAX_LINES, parseSamples, StreamModel } from '../src/renderer/src/stream';

const bytes = (s: string) => new TextEncoder().encode(s);

describe('parseSamples', () => {
  it.each([
    ['1,2,3', [['#1', 1], ['#2', 2], ['#3', 3]]],
    ['temp:21.5,hum:40', [['temp', 21.5], ['hum', 40]]],
    ['temp:21.5 hum:-4e2', [['temp', 21.5], ['hum', -400]]],
    ['a: 1\tb: 2', [['a', 1], ['b', 2]]],
    ['>v:3.3', [['v', 3.3]]],
    ['>v:1627551892437:3.3§V', [['v', 3.3]]],
    ['512', [['#1', 512]]],
    ['YL69,seq=518,adc=1991,mv=1607,errors=0,vdda=3306', [['seq', 518], ['adc', 1991], ['mv', 1607], ['errors', 0], ['vdda', 3306]]],
    ['T = 24.5C  H=40% state=ok', [['T', 24.5], ['H', 40]]],
  ])('%s', (text, want) => expect(parseSamples(text)).toEqual(want));
  it.each(['', 'state=ok', 'Boot ok v=1.2', 'a==1', 'http://x/?a=1', 'hello', 'Boot 1.2 ok', 'error: no sensor', '12:34:5x', '1,two,3', '>v:abc'])('not data: %s', (text) => expect(parseSamples(text)).toBeUndefined());
});

describe('StreamModel', () => {
  it('joins lines and UTF-8 characters split across chunks', () => {
    const m = new StreamModel(), b = bytes('sıcaklık:21\r\nx');
    for (let i = 0; i < b.length; i++) m.add([{ time: 1000 + i, data: b.subarray(i, i + 1) }]);
    expect(m.lines.map(lineText)).toEqual(['sıcaklık:21']);
    expect(m.lines[0].time).toBe(1000);
    expect(lineText(m.partial!)).toBe('x');
    expect(m.series.get('sıcaklık')).toEqual([21]);
  });
  it('keeps original bytes for hex view', () => {
    const m = new StreamModel();
    m.add([{ time: 1, data: Uint8Array.of(0, 255, 128, 10) }]);
    expect(lineHex(m.lines[0])).toBe('00 FF 80');
  });
  it('breaks endless lines without losing a byte', () => {
    const m = new StreamModel();
    m.add([{ time: 1, data: new Uint8Array(10_000).fill(65) }]);
    expect(m.lines.reduce((n, l) => n + l.bytes.length, 0) + m.partial!.bytes.length).toBe(10_000);
  });
  it('aligns series that start later and keeps time increasing', () => {
    const m = new StreamModel();
    m.add([{ time: 5, data: bytes('a:1\na:2\na:3,b:9\n') }]);
    expect(m.series.get('b')).toEqual([null, null, 9]);
    expect(m.times[0] < m.times[1] && m.times[1] < m.times[2]).toBe(true);
    expect(m.csv().split('\n')[3]).toMatch(/,3,9$/);
  });
  it('caps memory and counts removed lines', () => {
    const m = new StreamModel(), n = Math.floor(MAX_LINES * 1.1) + 10;
    m.add([{ time: 1, data: bytes('x\n'.repeat(n)) }]);
    expect(m.lines.length).toBe(MAX_LINES);
    expect(m.removed).toBe(n - MAX_LINES);
  });
});
