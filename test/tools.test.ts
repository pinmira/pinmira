import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { buildFs, fsPartition, planFs } from '../src/main/fsimage';
import { readFlags, withFlags, writeFlags } from '../src/main/project';
import { SerialService } from '../src/main/serial';
import { nextScale, uiScale } from '../src/shared/scale';
import { ownerOfFile, parseSources, splitFunction, symbols } from '../src/main/symbols';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-'));
afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));

describe('compiler flags of a project', () => {
  it('are kept in sketch.yaml next to everything else', () => {
    const t = withFlags('# note\ndefault_fqbn: a:b:c\n', ' -DX=1\n -O3 ');
    expect(t).toContain('# note'); expect(t).toContain('default_fqbn: a:b:c');
    fs.writeFileSync(path.join(tmp, 'sketch.yaml'), t);
    expect(readFlags(tmp)).toBe('-DX=1 -O3');
    writeFlags(tmp, ''); expect(fs.readFileSync(path.join(tmp, 'sketch.yaml'), 'utf8')).toBe('# note\ndefault_fqbn: a:b:c\n');
  });
  it('do not create an empty file', () => { const d = path.join(tmp, 'none'); fs.mkdirSync(d); writeFlags(d, ' '); expect(fs.readdirSync(d)).toEqual([]); expect(readFlags(d)).toBe(''); });
});

describe('serial log and sharing', () => {
  it('splits the log without losing bytes', async () => {
    const s = new SerialService(), dir = path.join(tmp, 'log');
    s.startLog(dir, 100);
    for (let i = 0; i < 25; i++) s.receive(Buffer.from(String(i).padStart(9, '0') + '\n'));
    s.stopLog(); await new Promise((r) => setTimeout(r, 200));
    const files = fs.readdirSync(dir).sort((a, b) => a.length - b.length || a.localeCompare(b));
    expect(files.length).toBe(3);
    expect(files.map((f) => fs.readFileSync(path.join(dir, f), 'utf8')).join('').trim().split('\n').map(Number)).toEqual(Array.from({ length: 25 }, (_, i) => i));
  });
  it('carries the raw bytes to another program', async () => {
    const s = new SerialService(); await s.share(true);
    const port = s.now().state.shared!; expect(port).toBeGreaterThan(0);
    const c = net.connect(port, '127.0.0.1'), got: Buffer[] = []; c.on('data', (d) => got.push(d as Buffer)); await new Promise((r) => c.once('connect', r)); await new Promise((r) => setTimeout(r, 50));
    s.receive(Uint8Array.from([0, 255, 10])); await new Promise((r) => setTimeout(r, 100));
    expect([...Buffer.concat(got)]).toEqual([0, 255, 10]);
    const closed = new Promise((r) => c.once('close', r)); await s.share(false); await closed;
    expect(s.now().state.shared).toBeUndefined();
  });
});

it('sizes the interface for the window', () => {
  expect(uiScale(1440, 860, 0)).toBe(1);
  expect(uiScale(1093, 574, 0)).toBe(0.85);
  expect(uiScale(1920, 1040, 0)).toBe(1.15);
  expect(uiScale(3840, 2080, 0)).toBeGreaterThan(1.7);
  expect(uiScale(3440, 860, 0)).toBe(1); // A wide but low window gets no bigger text.
  expect(uiScale(3840, 2080, 90)).toBe(0.9);
  expect([nextScale(1.15, 1), nextScale(1.15, -1), nextScale(2, 1), nextScale(0.8, -1)]).toEqual([125, 110, 200, 80]);
});

it('gives every byte of a merged function to the file it came from', () => {
  const s = parseSources('main.cpp:\nmain.cpp   10   0x100\n\nD:\\Projects\\Fan/Fan.ino:\nFan.ino   5   0x110\nFan.ino   6   0x118\n\nD:\\x\\cores\\arduino/main.cpp:\nmain.cpp   46   0x130\n');
  expect(s.map((x) => x.address)).toEqual([0x100, 0x110, 0x118, 0x130]);
  const parts = splitFunction(0x100, 0x40, s, 'core', (f) => ownerOfFile(f, 'D:/b', 'D:\\Projects\\Fan'));
  expect([...parts]).toEqual([['core', 0x20], ['sketch', 0x20]]);
});
// Needs PINMIRA_LTO_BUILD: a normal build of a project for arduino:avr, and PINMIRA_AVR_BIN.
const lto = process.env.PINMIRA_LTO_BUILD, avrBin = process.env.PINMIRA_AVR_BIN;
it.skipIf(!lto || !avrBin)('finds the project code inside a link-time optimised build', async () => {
  const list = await symbols(lto!, { 'compiler.path': avrBin! + '/', 'compiler.c.cmd': 'avr-gcc', 'compiler.c.flags': '-flto' }), of = (o: string) => list.filter((s) => s.kind !== 'ram' && s.owner === o).reduce((n, s) => n + s.size, 0);
  const whole = await symbols(lto!, { 'compiler.path': avrBin! + '/', 'compiler.c.cmd': 'avr-gcc' }), sum = (l: typeof list) => l.reduce((n, s) => n + s.size, 0);
  console.log(['sketch', 'core', 'toolchain'].map((o) => `${o} ${of(o)}`).join(', '));
  expect(sum(list)).toBe(sum(whole)); expect(of('sketch')).toBeGreaterThan(200);
});

describe('file system image', () => {
  it('finds the area in an ESP32 partition table', () => {
    expect(fsPartition('# Name, Type, SubType, Offset, Size\nnvs, data, nvs, 0x9000, 20K,\napp0, app, ota_0, 0x10000, 0x140000,\nspiffs, data, spiffs, 0x290000,0x160000,\n')).toEqual({ start: 0x290000, size: 0x160000 });
    expect(fsPartition('app0, app, factory, 0x10000, 1M\n')).toBeUndefined();
  });
  it('uses the spelling of the installed esptool', () => {
    const d = path.join(tmp, 'esp'); fs.mkdirSync(d, { recursive: true });
    for (const f of ['mklittlefs.exe', 'esptool.exe', 'mklittlefs', 'esptool']) fs.writeFileSync(path.join(d, f), '');
    fs.writeFileSync(path.join(d, 'partitions.csv'), 'spiffs, data, spiffs, 0x290000,0x160000,\n');
    const p = { 'build.mcu': 'esp32', 'runtime.tools.mklittlefs.path': d, 'runtime.tools.esptool_py.path': d }, args = (x: Record<string, string>) => planFs({ ...p, ...x }, d).upload('i.bin', 'COM9').args.join(' ');
    expect(args({ 'tools.esptool_py.upload.pattern_args': '--chip {build.mcu} write_flash -z' })).toBe('--chip esp32 --port COM9 --baud 460800 write_flash 0x290000 i.bin');
    expect(args({ 'tools.esptool_py.upload.pattern_args': '--chip {build.mcu} write-flash -z' })).toContain(' write-flash 0x290000 ');
  });
  it('explains what is missing', () => {
    expect(() => planFs({ 'build.mcu': 'atmega328p' }, tmp)).toThrow('FS_UNSUPPORTED');
    expect(() => planFs({ 'build.fs_start': '100', 'build.fs_end': '100' }, tmp)).toThrow('FS_NO_SPACE');
  });
  const tool = process.env.PINMIRA_MKLITTLEFS; // Folder of mklittlefs from a board package.
  it.skipIf(!tool)('packs files that come back unchanged, and reports files that do not fit', async () => {
    const sketch = path.join(tmp, 'Çizim'), data = path.join(sketch, 'data', 'web'); fs.mkdirSync(data, { recursive: true });
    const page = Buffer.from('<h1>Merhaba ğüşiöç</h1>'.repeat(500)); fs.writeFileSync(path.join(data, 'index.html'), page);
    const plan = planFs({ 'build.fs_start': '270000128', 'build.fs_end': String(270000128 + 65536), 'runtime.tools.pqt-mklittlefs.path': tool! }, tmp);
    const image = await buildFs(sketch, plan, tmp, () => {});
    expect(fs.statSync(image).size).toBe(65536);
    fs.mkdirSync(path.join(tmp, 'back'));
    spawnSync(plan.tool, ['-u', 'back', '-p', '256', '-b', '4096', '-s', '65536', image], { cwd: tmp }); // The tool only takes a relative folder here.
    expect(fs.readFileSync(path.join(tmp, 'back', 'web', 'index.html')).equals(page)).toBe(true);
    fs.writeFileSync(path.join(data, 'büyük.bin'), 'x');
    await expect(buildFs(sketch, plan, tmp, () => {})).rejects.toThrow('FS_NAME');
    fs.rmSync(path.join(data, 'büyük.bin'));
    fs.writeFileSync(path.join(data, 'big.bin'), Buffer.alloc(80000, 7));
    await expect(buildFs(sketch, plan, tmp, () => {})).rejects.toThrow('FS_FULL');
  });
});
