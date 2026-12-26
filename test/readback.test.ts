// Reading boards: file formats, finding the source again, and the commands for every board family.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, expect, it } from 'vitest';
import { attach, binToHex, collect, hexToBin, pack, readPlan, recall, remember, saveSource, texts, toBin, uf2ToBin, unpack, used } from '../src/main/readback';
import { Avr } from '../src/shared/avr';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-read-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const sketch = path.join(tmp, 'Isik'); fs.mkdirSync(path.join(sketch, 'src'), { recursive: true }); fs.writeFileSync(path.join(sketch, 'Isik.ino'), '// ışık ğüş\nvoid setup() {}\nvoid loop() {}\n'); fs.writeFileSync(path.join(sketch, 'src/a.h'), 'x'); fs.writeFileSync(path.join(sketch, 'foto.png'), 'no');
it('converts formats without loss', () => {
  const d = Buffer.alloc(70000, 255); for (let i = 0; i < 300; i++) d[(i * 233) % 70000] = i & 255; d[69999] = 1;
  expect(hexToBin(binToHex(d)).equals(d)).toBe(true); expect(used(Buffer.from([1, 2, 255, 255]))).toBe(2); expect(() => hexToBin(':0100000001FF')).toThrow('READ_DAMAGED');
});
it('finds the source of an upload again, wherever the chip starts', () => {
  const build = path.join(tmp, 'build'), store = path.join(tmp, 'store'); fs.mkdirSync(build); const prog = Buffer.from(Array.from({ length: 5000 }, (_, i) => (i * 31) & 255)); fs.writeFileSync(path.join(build, 'Isik.ino.hex'), binToHex(prog)); fs.writeFileSync(path.join(build, 'Isik.ino.with_bootloader.hex'), 'x');
  remember(store, build, collect(sketch, 'arduino:avr:uno'));
  const chip = Buffer.alloc(32768, 255); prog.copy(chip); chip.fill(7, 30720); expect(recall(store, chip, 0)?.files['Isik.ino']).toContain('ışık'); expect(Object.keys(recall(store, chip, 0)!.files).sort()).toEqual(['Isik.ino', 'src/a.h']);
  const esp = Buffer.alloc(200000, 255); prog.copy(esp, 0x10000); expect(recall(store, esp, 0x10000)?.name).toBe('Isik'); chip[10] ^= 1; expect(recall(store, chip, 0)).toBeUndefined();
  const dir = saveSource(recall(store, esp, 0x10000)!, path.join(tmp, 'out')); expect(fs.readFileSync(path.join(dir, 'Isik.ino'), 'utf8')).toContain('ğüş');
  const bad = saveSource({ name: 'K', fqbn: '', time: 0, files: { '../../evil.txt': 'x', 'K.ino': 'y' } }, path.join(tmp, 'out')); expect(fs.existsSync(path.join(tmp, 'evil.txt'))).toBe(false); expect(fs.readdirSync(bad)).toEqual(['K.ino']);
});
it('a damaged copy of the source is not taken', () => { const p = pack(collect(sketch, 'x')), d = Buffer.concat([Buffer.alloc(100, 1), p]); expect(unpack(d)?.name).toBe('Isik'); d[130] ^= 4; expect(unpack(d)).toBeUndefined(); expect(unpack(Buffer.from('PINMIRA1'))).toBeUndefined(); expect(p.subarray(0, 8).toString()).toBe('PINMIRA1'); expect(unpack(Buffer.concat([Buffer.from('KARTSRC1'), p.subarray(8)]))?.name).toBe('Isik'); });
const chips = process.env.PINMIRA_CHIPS;
it.skipIf(!chips)('puts the source behind real programs, which stay the same', () => {
  const one = path.join(tmp, 'avr'); fs.mkdirSync(one); fs.copyFileSync(path.join(chips!, 'AvrLocals/AvrLocals.ino.hex'), path.join(one, 'AvrLocals.ino.hex')); const before = toBin(path.join(one, 'AvrLocals.ino.hex')), n = used(before), src = collect(sketch, 'x');
  expect(attach(one, src, n + 20)).toBe('full'); expect(attach(one, src, 30720)).toBe('ok'); const after = toBin(path.join(one, 'AvrLocals.ino.hex')); expect(after.subarray(0, n).equals(before.subarray(0, n))).toBe(true); expect(unpack(after)?.files['Isik.ino']).toContain('ışık');
  expect(() => new Avr(fs.readFileSync(path.join(one, 'AvrLocals.ino.hex'), 'utf8')).run(50)).not.toThrow();
  const two = path.join(tmp, 'pico'); fs.mkdirSync(two); fs.copyFileSync(path.join(chips!, 'PicoPins/PicoPins.ino.uf2'), path.join(two, 'PicoPins.ino.uf2')); const p0 = uf2ToBin(fs.readFileSync(path.join(two, 'PicoPins.ino.uf2'))); expect(attach(two, src, 2 << 20)).toBe('ok'); const p1 = toBin(path.join(two, 'PicoPins.ino.uf2')); expect(p1.subarray(0, used(p0)).equals(p0.subarray(0, used(p0)))).toBe(true); expect(unpack(p1)?.name).toBe('Isik');
});
it('shows texts, not noise', () => { const d = Buffer.concat([Buffer.from([1, 2, 3]), Buffer.from('Sıcaklık ölçülüyor\0'), Buffer.from("!P?OOO_O #+$+%+y\0"), Buffer.from([200, 201]), Buffer.from('Efekt \0error: no sensor\0ab')]); expect(texts(d)).toEqual(['Sıcaklık ölçülüyor', 'error: no sensor']); });
const packs = process.env.PINMIRA_PACKAGES;
it.skipIf(!packs)('knows how to read every family', () => {
  const tool = (p: string) => { const d = path.join(packs!, p); return path.join(d, fs.readdirSync(d).sort().at(-1)!); }, cmd = (p: Record<string, string>) => { const x = readPlan(p, { port: 'COM9', drives: [] }).read('C:/t/program.x')[0] as { exe: string; args: string[] }; return `${path.basename(x.exe)} ${x.args.join(' ')}`; };
  expect(cmd({ 'upload.tool.default': 'avrdude', 'build.mcu': 'atmega328p', 'upload.protocol': 'arduino', 'upload.speed': '57600', 'runtime.tools.avrdude.path': tool('arduino/tools/avrdude'), 'tools.avrdude.path': '{runtime.tools.avrdude.path}' })).toMatch(/^avrdude\.exe -C .*avrdude\.conf -p atmega328p -c arduino -P COM9 -b 57600 -U flash:r:program\.x:i$/);
  expect(cmd({ 'upload.tool.default': 'esptool_py', 'build.mcu': 'esp32s3', 'build.flash_size': '8MB', 'upload.speed': '921600', 'runtime.tools.esptool_py.path': tool('esp32/tools/esptool_py'), 'tools.esptool_py.upload.pattern_args': 'write-flash' })).toMatch(/--chip esp32s3 --port COM9 --baud 921600 read-flash 0 ALL C:\/t/);
  expect(cmd({ 'build.mcu': 'rp2040', 'build.chip': 'rp2040', 'runtime.tools.pqt-picotool.path': tool('rp2040/tools/pqt-picotool') })).toBe('picotool.exe save -a C:/t/program.x -f');
  expect(cmd({ 'upload.tool.default': 'bossac', 'build.mcu': 'cortex-m0plus', 'build.variant': 'mkrzero', 'build.extra_flags': '-D__SAMD21G18A__', 'upload.offset': '0x2000', 'upload.maximum_size': '262144', 'runtime.tools.bossac.path': tool('arduino/tools/bossac') })).toBe('bossac.exe --port=COM9 -U --offset=0x2000 -r0x40000 C:/t/program.x -R');
  expect(() => readPlan({ 'upload.tool.default': 'teensyloader', 'build.mcu': 'imxrt1062' }, { port: 'COM9' })).toThrow('READ_CLOSED'); expect(() => readPlan({ 'upload.tool.default': 'ujprog', 'build.mcu': 'f32c' }, { port: 'COM9' })).toThrow('READ_UNSUPPORTED');
});
