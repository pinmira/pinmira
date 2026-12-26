import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, expect, it } from 'vitest';
import type { Firmware } from '../src/shared/api';
import { bootrom } from '../src/main/bootrom';
import { newPython, sketchbook } from '../src/main/files';
import { firmwareFile, install, projectFiles, PyBoard } from '../src/main/micropython';
import type { SerialService } from '../src/main/serial';
import { parseExample } from '../src/shared/examples';
import { parseLesson } from '../src/shared/lessons';
import { Pico } from '../src/shared/pico';
import { crc32, forBoard, isPython, pyHint, traceback } from '../src/shared/python';
import { lookUp, lookUpPython, parseReference } from '../src/shared/reference';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-py-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
it('tells a MicroPython project from a sketch', () => {
  expect([isPython(['main.py', 'a.txt']), isPython(['a.ino', 'tool.py']), isPython(['a.txt'])]).toEqual([true, false, false]);
  expect(['main.py', 'lib/a.py', 'data.json', '.git/x', 'README.md', '__pycache__/a.pyc', 'build/x', 'main.py.pinmira-tmp'].filter(forBoard)).toEqual(['main.py', 'lib/a.py', 'data.json']);
  const d = path.join(tmp, 'Proje'); newPython(d); expect(fs.readFileSync(path.join(d, 'main.py'), 'utf8')).toContain('while True'); expect(() => newPython(d)).toThrow('EXISTS'); expect(sketchbook(tmp).map((x) => x.name)).toEqual(['Proje']);
  fs.mkdirSync(path.join(d, 'lib')); fs.writeFileSync(path.join(d, 'lib/x.py'), ''); fs.writeFileSync(path.join(d, 'notes.md'), 'x'); expect(projectFiles(d).map((f) => f.path)).toEqual(['lib/x.py', 'main.py']);
});
it('reads error reports', () => {
  const r = 'Traceback (most recent call last):\r\n  File "<stdin>", line 1, in <module>\r\n  File "main.py", line 7, in <module>\r\n  File "lib/a.py", line 3, in f\r\nZeroDivisionError: divide by zero\r\n';
  expect(traceback(r, (f) => f !== '<stdin>')).toEqual({ file: 'lib/a.py', line: 3, message: 'ZeroDivisionError: divide by zero' }); expect(traceback(r, (f) => f === 'main.py')?.line).toBe(7); expect(traceback('  File "a.py", line 2\nSyntaxError: invalid syntax\n')).toMatchObject({ line: 2 }); expect(traceback('')).toBeUndefined();
  expect(pyHint('ZeroDivisionError: divide by zero')).toBeTruthy(); expect(pyHint('SomethingElse')).toBeUndefined(); expect(crc32(new TextEncoder().encode('123456789'))).toBe(0xcbf43926);
});
it('knows Python in lessons, examples and the reference', () => {
  const l = parseLesson('x', 'track: python\ntitle: T\ngoal: G\n---\n:::py GP14 A0\nprint(1)\n:::\n', 'en'); expect(l.blocks[0]).toEqual({ type: 'run', python: true, code: 'print(1)\n', inputs: ['GP14', 'A0'] });
  const e = parseExample('x', 'name: A\nlang: python\ntitle: T\ncat: python\nabout: B\n---\nprint(1)\n---lib/b.py\nx = 1\n', 'en'); expect(e.files.map((f) => f.name)).toEqual(['main.py', 'lib/b.py']); expect(e.files[0].text).toBe('# T\n#\n# B\n\nprint(1)\n');
  const list = [...parseReference('a', 'group: G\n---\n# print\nC\nuse: print(x)\n', 'en'), ...parseReference('b', 'group: P\nlang: python\n---\n# print\nPy\nuse: print(x)\n# Pin.value\nV\nuse: pin.value()\n# time.sleep_ms\nS\nuse: time.sleep_ms(n)\n', 'en')];
  expect(lookUp(list, 'print')?.about).toBe('C'); expect(lookUpPython(list, 'print')?.about).toBe('Py'); expect(lookUpPython(list, 'value', 'led.', 'from machine import Pin\nled = Pin(15, Pin.OUT)\n')?.name).toBe('Pin.value'); expect(lookUpPython(list, 'sleep_ms', 'time.')?.name).toBe('time.sleep_ms'); expect(lookUpPython(list, 'sleep_ms', '', 'from time import sleep_ms\n')?.name).toBe('time.sleep_ms'); expect(lookUpPython(list, 'value', 'self.led.', 'class A:\n  def __init__(self):\n    self.led = Pin(1)\n')?.name).toBe('Pin.value'); expect(lookUpPython(list, 'value', 'x.', '')?.name).toBe('Pin.value'); expect(lookUpPython([...list, ...parseReference('c', 'group: P\nlang: python\n---\n# Timer.value\nT\nuse: x\n', 'en')], 'value', 'x.', '')).toBeUndefined();
});
it('takes only a real program as MicroPython', async () => {
  const boards = JSON.parse(fs.readFileSync(path.resolve(import.meta.dirname, '../resources/micropython/boards.json'), 'utf8')) as Firmware[]; expect(boards.length).toBeGreaterThan(200); expect(boards.find((b) => b.id === 'RPI_PICO')).toMatchObject({ how: 'uf2', mcu: 'rp2040' }); expect(boards.find((b) => b.id === 'ESP32_GENERIC')).toMatchObject({ how: 'esp', at: 4096 }); expect(boards.find((b) => b.id === 'ESP32_GENERIC_S3')?.at).toBe(0);
  const pico = boards.find((b) => b.id === 'RPI_PICO')!, own = fs.readFileSync(path.resolve(import.meta.dirname, '../resources/micropython/RPI_PICO.uf2')), give = (d: Uint8Array) => async () => new Response(d as BodyInit);
  await expect(firmwareFile(pico, path.join(tmp, 'a'), give(Buffer.alloc(200000)))).rejects.toThrow('PYTHON_DOWNLOAD'); await expect(firmwareFile({ ...pico, file: '/resources/firmware/../../x' }, tmp, give(own))).rejects.toThrow('PYTHON_NO_FILE');
  // A drive as a board shows it: the right chip gets the file, another one nothing.
  const drive = path.join(tmp, 'drive'); fs.mkdirSync(drive); const o = { port: '', packages: tmp, tools: path.join(tmp, 't'), get: give(own), board: {} as PyBoard, serial: {} as SerialService, run: async () => {}, log: () => {}, all: () => (fs.existsSync(drive) ? [drive] : []) };
  fs.writeFileSync(path.join(drive, 'INFO_UF2.TXT'), 'UF2 Bootloader\nModel: Raspberry Pi RP2350\nBoard-ID: RP2350\n'); await expect(install(pico, o)).rejects.toThrow('PYTHON_WRONG_CHIP'); expect(fs.readdirSync(drive)).toEqual(['INFO_UF2.TXT']);
  fs.writeFileSync(path.join(drive, 'INFO_UF2.TXT'), 'UF2 Bootloader\nModel: Raspberry Pi RP2\nBoard-ID: RPI-RP2\n'); setTimeout(() => fs.renameSync(drive, drive + '-gone'), 900); await install(pico, o); expect(fs.readdirSync(drive + '-gone')).toContain(path.basename(pico.file!));
  await expect(install(pico, o)).rejects.toThrow('PYTHON_BOOTSEL'); const args: string[][] = []; await expect(install(boards.find((b) => b.id === 'ESP32_GENERIC')!, { ...o, run: async (_e, a) => { args.push(a); } })).rejects.toThrow('PYTHON_PORT');
}, 30000);

const rom = process.env.PINMIRA_BOOTROM;
it.skipIf(!rom)('runs, stops, writes and lists on a board', async () => {
  // The real MicroPython on the simulated Pico stands in for a board at a serial port.
  const chip = new Pico(new Uint8Array(fs.readFileSync(path.resolve(import.meta.dirname, '../resources/micropython/RPI_PICO.uf2'))), await bootrom(rom!, (u, i) => fetch(u, i))); chip.run(1500);
  let shown = ''; const serial = Object.assign(new EventEmitter(), { current: undefined as { path: string; baudRate: number } | undefined, tap: undefined as ((d: Uint8Array) => void) | undefined, open: async (x: { path: string; baudRate: number }) => { serial.current = x; }, close: async () => { serial.current = undefined; }, write: async (d: Uint8Array) => { chip.send(d); }, show: (d: Uint8Array) => { shown += Buffer.from(d).toString('latin1'); } });
  chip.onSerial = (b) => { const d = Uint8Array.of(b); if (serial.tap) serial.tap(d); else serial.show(d); }; const clock = setInterval(() => chip.run(40), 4);
  const board = new PyBoard(serial as unknown as SerialService, () => undefined), wait = async (f: () => boolean) => { for (let i = 0; i < 1500 && !f(); i++) await new Promise((ok) => setTimeout(ok, 10)); expect(f()).toBe(true); };
  try {
    const done: unknown[] = [], states: boolean[] = []; board.on('done', (p) => done.push(p)); board.on('running', (x) => states.push(x));
    await board.run('COM9', 'main.py', 'print("a")\nx = 1/0\n'); await wait(() => done.length === 1); expect(done[0]).toEqual({ file: 'main.py', line: 2, message: 'ZeroDivisionError: divide by zero' }); expect(shown).toContain('a\r\n'); expect(shown).toContain('File "main.py", line 2'); await wait(() => states.length === 2);
    await board.run('COM9', 'main.py', 'try:\n  print("kalan", x)\nexcept NameError:\n  print("temiz")\n'); await wait(() => shown.includes('temiz')); await wait(() => states.length === 4); done.pop(); states.length = 2;
    shown = ''; await board.run('COM9', 'main.py', 'import time\nn=0\nwhile True:\n  n+=1\n  print("n", n)\n  time.sleep_ms(100)\n'); await wait(() => shown.includes('n 3')); await board.stop(); await wait(() => done.length === 2); expect(done[1]).toMatchObject({ message: expect.stringContaining('KeyboardInterrupt') }); await wait(() => states.length === 4);
    const d = path.join(tmp, 'Karta'); fs.mkdirSync(path.join(d, 'lib'), { recursive: true }); fs.writeFileSync(path.join(d, 'main.py'), 'import yardim\nprint("BASLADI", yardim.x)\n'); fs.writeFileSync(path.join(d, 'lib/yardim.py'), 'x = 42\n');
    shown = ''; expect(await board.upload('COM9', d, () => {})).toEqual({ sent: ['lib/yardim.py', 'main.py'], same: 0 }); await wait(() => shown.includes('BASLADI 42'));
    fs.writeFileSync(path.join(d, 'main.py'), 'import yardim\nprint("YENI", yardim.x)\n'); shown = ''; expect(await board.upload('COM9', d, () => {})).toEqual({ sent: ['main.py'], same: 1 }); await wait(() => shown.includes('YENI 42'));
    const l = await board.files('COM9'); expect(l.files.map((f) => f.path)).toEqual(['lib/yardim.py', 'main.py']); expect(l.machine).toContain('Pico'); expect(l.free).toBeGreaterThan(1e6);
    expect(Buffer.from(await board.get('COM9', 'lib/yardim.py')).toString()).toBe('x = 42\n'); await board.remove('COM9', 'main.py'); expect((await board.files('COM9')).files.length).toBe(1);
    shown = ''; await board.restart('COM9'); await wait(() => shown.includes('MicroPython v'));
  } finally { clearInterval(clock); }
}, 120000);
