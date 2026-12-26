import { describe, expect, it } from 'vitest';
import { probeProblem } from '../src/main/debug';
import { parseGlobals, parseLines } from '../src/main/dwarf';
import { parseMi } from '../src/main/gdb';
import { decodeOpenOcd } from '../src/main/openocd';
import { readVar } from '../src/shared/simvar';

describe('GDB/MI', () => {
  it('reads nested values, named list items and octal UTF-8', () => {
    const v = parseMi('reason="breakpoint-hit",frame={func="loop",args=[],line="12"},stack=[frame={level="0"},frame={level="1"}],p="Klas\\303\\266r\\\\a.ino"');
    expect(v.reason).toBe('breakpoint-hit');
    expect(v.frame).toEqual({ func: 'loop', args: [], line: '12' });
    expect(v.stack).toEqual([{ level: '0' }, { level: '1' }]);
    expect(v.p).toBe('Klasör\\a.ino');
  });
  it('survives an empty record and a value with escaped quotes', () => {
    expect(parseMi('')).toEqual({});
    expect(parseMi('value="\\"hi\\""').value).toBe('"hi"');
  });
});

describe('AVR debug information', () => {
  it('reads line entries', () => {
    expect(parseLines('CU: C:\\x\\a.ino:\nFile name   Line number    Starting address\na.ino        14            0x2f4\nmain.cpp      1                0\n'))
      .toEqual([{ file: 'a.ino', line: 14, address: 0x2f4 }, { file: 'main.cpp', line: 1, address: 0 }]);
  });
  it('reads globals through typedefs and arrays, and skips ones without RAM', () => {
    const out = [
      ' <1><10>: Abbrev Number: 2 (DW_TAG_base_type)', '    <11>   DW_AT_byte_size   : 2', '    <12>   DW_AT_encoding    : 5\t(signed)', '    <13>   DW_AT_name        : int',
      ' <1><20>: Abbrev Number: 3 (DW_TAG_volatile_type)', '    <21>   DW_AT_type        : <0x10>',
      ' <1><30>: Abbrev Number: 4 (DW_TAG_array_type)', '    <31>   DW_AT_type        : <0x10>',
      ' <2><38>: Abbrev Number: 5 (DW_TAG_subrange_type)', '    <39>   DW_AT_upper_bound : 2',
      ' <1><40>: Abbrev Number: 6 (DW_TAG_variable)', '    <41>   DW_AT_name        : (indirect string, offset: 0x1f): counter', '    <42>   DW_AT_type        : <0x20>', '    <43>   DW_AT_location    : 5 byte block: 3 0 1 80 0 \t(DW_OP_addr: 800100)',
      ' <1><50>: Abbrev Number: 6 (DW_TAG_variable)', '    <51>   DW_AT_name        : list', '    <52>   DW_AT_type        : <0x30>', '    <53>   DW_AT_location    : 5 byte block: 3 2 1 80 0 \t(DW_OP_addr: 800102)',
      ' <1><60>: Abbrev Number: 6 (DW_TAG_variable)', '    <61>   DW_AT_name        : table', '    <62>   DW_AT_type        : <0x10>', '    <63>   DW_AT_location    : 5 byte block: 3 2 1 0 0 \t(DW_OP_addr: 102)'].join('\n');
    const g = parseGlobals(out);
    expect(g).toEqual([{ name: 'counter', address: 0x100, type: 'int', size: 2, count: 1 }, { name: 'list', address: 0x102, type: 'int', size: 2, count: 3 }]);
    const memory = new Uint8Array(0x900); memory.set([0xfe, 0xff, 1, 0, 2, 0, 3, 0], 0x100);
    expect(g.map((v) => readVar(v, memory))).toEqual(['-2', '[1, 2, 3]']);
  });
});

describe('probe problems', () => {
  it('names the cause', () => {
    expect(probeProblem('Error: open failed')).toBe('PROBE_NOT_FOUND');
    expect(probeProblem('Error: init mode failed (unable to connect to the target)')).toBe('PROBE_NO_TARGET');
    expect(probeProblem('Error: libusb_open() failed with LIBUSB_ERROR_ACCESS')).toBe('PROBE_DRIVER');
  });
  it('decodes the OpenOCD configuration', () => {
    const field = (n: number, s: string) => { const b = Buffer.from(s); return Buffer.concat([Buffer.from([(n << 3) | 2, b.length]), b]); };
    expect(decodeOpenOcd(Buffer.concat([field(1, 'C:/o'), field(2, 'C:/s'), field(3, 'a.cfg'), field(3, 'b.cfg')]))).toEqual({ path: 'C:/o', scripts_dir: 'C:/s', scripts: ['a.cfg', 'b.cfg'] });
  });
});
