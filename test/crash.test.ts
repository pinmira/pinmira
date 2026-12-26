import { describe, expect, it } from 'vitest';
import { crashAddresses, decodeCrash } from '../src/main/crash';

describe('ESP crash reports', () => {
  it('reads an ESP32 backtrace', () => {
    expect(crashAddresses('hello\nGuru Meditation Error: Core  1 panic\'ed (LoadProhibited).\nPC      : 0x400d1234  PS      : 0x00060930\nBacktrace: 0x400d1234:0x3ffb1f90 0x400d1300:0x3ffb1fb0\n')).toEqual(['0x400d1234', '0x400d1300']);
  });
  it('reads an ESP32-C3 register dump and an ESP8266 stack', () => {
    expect(crashAddresses('Guru Meditation Error: Core  0 panic\'ed\nMEPC    : 0x42000120  RA      : 0x42000200  SP      : 0x3fc93e10\n')).toEqual(['0x42000120', '0x42000200']);
    expect(crashAddresses('Exception (28):\nepc1=0x4020102e epc2=0x00000000\n>>>stack>>>\n3ffffdc0:  3ffe8510 00000001 40201055 3ffee5a4\n3ffffdd0:  402010b8 deadbeef feefeffe 40100123\n<<<stack<<<\n')).toEqual(['0x4020102e', '0x40201055', '0x402010b8', '0x40100123']);
  });
  it('uses only the newest report and ignores normal text', () => {
    expect(crashAddresses('Backtrace: 0x400d0001:0x3ffb0000\nrestart\nGuru Meditation\nBacktrace: 0x400d0002:0x3ffb0000\n')).toEqual(['0x400d0002']);
    expect(crashAddresses('value 40201055 and 0x400d1234\n')).toEqual([]);
  });
  // PINMIRA_ESP_BUILD: an ESP8266 build folder; PINMIRA_ESP_TOOLS: its compiler folder.
  it.skipIf(!process.env.PINMIRA_ESP_BUILD)('finds source lines in a real build', async () => {
    const { execFileSync } = await import('node:child_process'), { readdirSync } = await import('node:fs');
    const build = process.env.PINMIRA_ESP_BUILD!, tools = process.env.PINMIRA_ESP_TOOLS!, elf = build + '/' + readdirSync(build).find((f) => f.endsWith('.elf'));
    const sym = execFileSync(tools + '/xtensa-lx106-elf-nm', [elf], { encoding: 'utf8' }), loop = /^(\w{8}) T loop$/m.exec(sym)![1];
    const r = await decodeCrash('Exception (28):\nepc1=0x' + (parseInt(loop, 16) + 3).toString(16) + ' epc2=0x00000000\n', build, { 'compiler.path': tools + '/', 'compiler.c.cmd': 'xtensa-lx106-elf-gcc' });
    expect(r[0].name).toBe('loop');
    expect(r[0].file).toMatch(/\.ino$/);
    expect(r[0].line).toBeGreaterThan(0);
  });
});
