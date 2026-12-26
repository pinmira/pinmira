import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { copyExample, decode, encode, exportProgram, legacyPage, readText, setLocale, writeText } from '../src/main/files';
import { onDisk } from '../src/main/indexes';
import { SerialService } from '../src/main/serial';
import { mark, risks, riskyFlags } from '../src/main/trust';
import { findUpdate, newer, repoOf } from '../src/main/update';
import { mismatch } from '../src/shared/boards';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const project = (name: string, yaml?: string) => { const d = path.join(tmp, name); fs.mkdirSync(d, { recursive: true }); if (yaml) fs.writeFileSync(path.join(d, 'sketch.yaml'), yaml); return d; };

describe('projects that bring their own build settings', () => {
  it('lets ordinary flags pass and stops those that can start programs or write files', () => {
    expect(riskyFlags('-DDEBUG=1 -DNAME="a b" -Wextra -Werror=return-type -O2 -g -std=gnu++17 -fno-exceptions -mcall-prologues -ID:/inc -w')).toEqual([]);
    for (const f of ['-wrapper x.bat', '-fplugin=x.dll', '-B.', '-specs=x', '@options.txt', '-Wl,-T,x.ld', '-Wa,-a=x', '-Wp,-MD,x', '-o x', '-save-temps', '-fdump-tree-all=x', '-fuse-ld=x', '-Xassembler -a', 'x.cpp', '"-wrapper" x', "-wra'pper' x", '-fprofile-generate=x', '-include x.h'])
      expect(riskyFlags(f), f).not.toEqual([]);
  });
  it('names foreign package addresses, but not known ones', () => {
    const d = project('Url', 'profiles:\n  a:\n    fqbn: x:y:z\n    platforms:\n      - platform: x:y (1.0.0)\n        platform_index_url: https://evil.example/package_x_index.json\n      - platform: esp32:esp32 (3.0.0)\n        platform_index_url: https://espressif.github.io/arduino-esp32/package_esp32_index.json\n');
    expect(risks(d, ['https://espressif.github.io/arduino-esp32/package_esp32_index.json'])).toEqual(['url https://evil.example/package_x_index.json']);
    expect(risks(project('Plain'), [])).toEqual([]);
    expect(mark(['a', 'b'])).toBe(mark(['b', 'a'])); expect(mark(['a'])).not.toBe(mark(['a', 'b']));
  });
});
describe('files', () => {
  const old = Buffer.from([0x2f, 0x2f, 0x73, 0xfd, 0x63, 0x61, 0x6b, 0x6c, 0xfd, 0x6b, 0x20, 0xf0, 0xfe, 0x0d, 0x0a]);
  it('keeps the letters and the code page of an old Turkish file', () => {
    setLocale('tr-TR');
    const f = path.join(tmp, 'eski.ino'); fs.writeFileSync(f, old);
    expect(readText(f)).toBe('//sıcaklık ğş\r\n');
    writeText(f, readText(f)); expect(fs.readFileSync(f).equals(old)).toBe(true);
    writeText(f, readText(f).replace('ğş', 'Ğ')); expect(fs.readFileSync(f).subarray(-3)).toEqual(Buffer.from([0xd0, 0x0d, 0x0a]));
    writeText(f, readText(f) + '→'); expect(fs.readFileSync(f, 'utf8')).toBe('//sıcaklık Ğ\r\n→'); // Not in the code page, so UTF-8.
    expect([legacyPage('de-DE'), legacyPage('pl'), legacyPage('ru-RU')]).toEqual(['windows-1252', 'windows-1250', 'windows-1251']);
    expect(encode('ş').toString('utf8')).toBe('ş'); expect(decode(Buffer.from('\ufeffa'))).toBe('\ufeffa');
  });
  it('never writes over a change of another program or a read-only file', () => {
    const f = path.join(tmp, 'a.ino'); fs.writeFileSync(f, 'disk');
    expect(() => writeText(f, 'mine', 'older')).toThrow('CHANGED_ON_DISK'); expect(fs.readFileSync(f, 'utf8')).toBe('disk');
    writeText(f, 'mine', 'disk'); expect(fs.readFileSync(f, 'utf8')).toBe('mine');
    fs.chmodSync(f, 0o444); expect(() => writeText(f, 'x')).toThrow(/EPERM|EACCES/); expect(fs.readFileSync(f, 'utf8')).toBe('mine'); fs.chmodSync(f, 0o644);
    expect(fs.readdirSync(tmp).filter((x) => x.endsWith('.pinmira-tmp'))).toEqual([]);
  });
  it('copies examples and exports the built program', () => {
    const lib = path.join(tmp, 'lib', 'Sweep'), to = path.join(tmp, 'Mine'); fs.mkdirSync(lib, { recursive: true }); fs.writeFileSync(path.join(lib, 'Sweep.ino'), 'x');
    expect(path.basename(copyExample(lib, to))).toBe('Sweep');
    const second = copyExample(lib, to); expect(fs.readdirSync(second)).toEqual(['Sweep_2.ino']);
    const build = path.join(tmp, 'work'); fs.mkdirSync(build); for (const n of ['A.ino.hex', 'A.ino.elf', 'x.o', 'build.options.json']) fs.writeFileSync(path.join(build, n), n);
    const r = exportProgram(build, second, 'arduino:avr:uno:cpu=1');
    expect(r.files.sort()).toEqual(['A.ino.elf', 'A.ino.hex']); expect(fs.existsSync(path.join(second, 'build', 'arduino.avr.uno', 'A.ino.hex'))).toBe(true);
  });
});
it('notices a board of another family on the port', () => {
  const port = (vid: string, boards: string[] = []) => ({ address: 'COM6', label: 'COM6', protocol: 'serial', protocolLabel: '', hardwareId: '', properties: { vid }, boards: boards.map((fqbn) => ({ name: fqbn, fqbn })) });
  expect(mismatch(port('0x0483'), 'arduino:avr:nano')).toBe('STM32'); expect(mismatch(port('0x0483'), 'STMicroelectronics:stm32:GenF1')).toBeUndefined();
  expect(mismatch(port('0x0403'), 'arduino:avr:nano')).toBeUndefined(); expect(mismatch(port('0x2341', ['arduino:avr:mega']), 'arduino:samd:mkr1000')).toBe('arduino:avr:mega'); expect(mismatch(undefined, 'a:b:c')).toBeUndefined();
});
it('refuses package lists over plain http', () => { expect(onDisk(tmp, ['http://x.example/package_a_index.json', 'http://x.example/a'])).toEqual([]); });
it('does not let a web page send data to the board', async () => {
  const s = new SerialService(), sent: string[] = []; s.write = async (d) => { sent.push(Buffer.from(d).toString()); };
  await s.share(true); const port = s.now().state.shared!;
  await fetch(`http://127.0.0.1:${port}/`, { method: 'POST', body: 'erase' }).catch(() => {});
  const c = net.connect(port, '127.0.0.1'); await new Promise((ok) => c.once('connect', ok)); c.write('led 1\n');
  for (let i = 0; i < 100 && !sent.length; i++) await new Promise((r) => setTimeout(r, 10));
  c.destroy(); await s.share(false);
  expect(sent).toEqual(['led 1\n']);
});
it('finds a newer release', async () => {
  expect([newer('0.2.0', '0.1.9'), newer('v1.0', '1.0.0'), newer('1.0.0', '1.0.0-beta.1'), newer('0.10.0', '0.9.0')]).toEqual([true, false, true, true]);
  expect([repoOf('git+https://github.com/a/b-c.git'), repoOf('https://github.com/a/b'), repoOf(undefined)]).toEqual(['a/b-c', 'a/b', undefined]);
  const get = async () => ({ ok: true, json: async () => ({ tag_name: 'v0.3.0' }) });
  expect(await findUpdate('a/b', '0.1.0', get)).toEqual({ version: '0.3.0', url: 'https://github.com/a/b/releases/tag/v0.3.0' });
  expect(await findUpdate('a/b', '0.3.0', get)).toBeNull(); expect(await findUpdate(undefined, '0.1.0', get)).toBeNull();
});
