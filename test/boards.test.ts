// Every way into a chip, against stand-ins that answer as the data sheets say, and the choice of the way for all known boards.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, expect, it } from 'vitest';
import { circuitPython, microPython, touch, uf2Drive } from '../src/main/boardfiles';
import { FILES, openocd, probe, script, span } from '../src/main/probe';
import { attach, programmerProps, readBoard, readPlan, recall, remember, runSteps, uf2ToBin } from '../src/main/readback';
import { dfuFlash, isProgram, Rom, stm32, type Link } from '../src/main/stm32';
import { route, type Way } from '../src/shared/chips';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-boards-')), dir = (n: string) => { const d = path.join(tmp, n); fs.mkdirSync(d, { recursive: true }); return d; }; afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const BASE = 0x08000000, xor = (d: number[]) => d.reduce((a, b) => a ^ b, 0);
const program = (n: number) => { const d = Buffer.from(Array.from({ length: n }, (_, i) => (i * 37 + (i >> 8)) & 255)); d.writeUInt32LE(0x20005000, 0); d.writeUInt32LE(BASE + 0x101, 4); return d; };

/** The loader in the ROM of an STM32, after ST AN3155. */
class Chip implements Link {
  flash: Buffer; out: number[] = []; log: number[] = []; private buf: number[] = []; private step?: (b: number[]) => boolean; awake = false; erased = false;
  constructor(size: number, public o: { locked?: boolean; extended?: boolean; dead?: boolean; talks?: string; noise?: number; stuck?: number } = {}) { this.flash = Buffer.alloc(size, 255); }
  async write(d: Buffer) { if (this.o.dead) return; if (this.o.talks) { this.out.push(...Buffer.from(this.o.talks)); return; } for (const b of d) this.take(b); }
  async read(n: number) { return Buffer.from(this.out.splice(0, n)); } clear() { this.out = []; } async close() {}
  private say(...b: number[]) { this.out.push(...b); }
  private take(b: number) {
    if (!this.awake) { if (b === 0x7f) { this.awake = true; this.say(0x79); } return; }
    this.buf.push(b); const done = this.step;
    if (done) { if (done(this.buf)) this.buf = []; return; }
    if (this.buf.length < 2) return;
    const [c, i] = this.buf; this.buf = []; if ((c ^ i) !== 255) { this.say(0x1f); return; }
    this.log.push(c); const er = this.o.extended ? 0x44 : 0x43;
    if (c === 0) { this.say(0x79, 7, 0x22, 0, 2, 0x11, 0x21, 0x31, er, 0x92, 0x79); return; }
    if (c === 2) { this.say(0x79, 1, 4, 0x10, 0x79); return; }
    if (this.o.locked) { this.say(0x1f, 0x1f); return; }
    const address = (then: (at: number) => void) => { this.step = (x) => { if (x.length < 5) return false; this.step = undefined; const at = Buffer.from(x).readUInt32BE(0) - BASE; if (xor(x) || at < 0 || at >= this.flash.length) { this.say(0x1f); return true; } this.say(0x79); then(at); return true; }; };
    this.say(0x79);
    if (c === 0x11) address((at) => { this.step = (x) => { if (x.length < 2) return false; this.step = undefined; if ((x[0] ^ x[1]) !== 255) { this.say(0x1f); return true; } this.say(0x79); if (this.o.stuck !== undefined && at >= this.o.stuck) return true; this.say(...this.flash.subarray(at, at + x[0] + 1)); return true; }; });
    if (c === 0x31) address((at) => { this.step = (x) => { if (x.length < x[0] + 3) return false; this.step = undefined; if (xor(x) || (x[0] + 1) % 4 || !this.erased) { this.say(0x1f); return true; } Buffer.from(x.slice(1, -1)).copy(this.flash, at); if (this.o.noise === at) this.flash[at] ^= 1; this.say(0x79); return true; }; });
    if (c === 0x21) address(() => {});
    if (c === er) this.step = (x) => { const want = this.o.extended ? [255, 255, 0] : [255, 0]; if (x.length < want.length) return false; this.step = undefined; if (x.every((v, k) => v === want[k])) { this.flash.fill(255); this.erased = true; this.say(0x79); } else this.say(0x1f); return true; };
  }
}
it('reads and restores an STM32 over its serial loader', async () => {
  for (const extended of [false, true]) {
    const c = new Chip(65536, { extended }), p = program(20001); p.copy(c.flash); const r = new Rom(c, 50); expect(await r.connect()).toBe(true); expect(r.id).toBe(0x410);
    const all = await r.readAll(BASE, 65536); expect(all.equals(c.flash)).toBe(true); expect(await new Rom(c, 50).connect()).toBe(true); // awake already
    c.flash.fill(1); await r.writeAll(BASE, all); expect(c.flash.equals(all)).toBe(true); expect(c.log).toContain(0x21);
    expect(c.log).not.toContain(0x92); // Would erase a protected chip.
  }
  const big = new Chip(131072); program(100).copy(big.flash); const r = new Rom(big, 50); await r.connect(); expect((await r.readAll(BASE, 65536)).length).toBe(131072);
  const hang = new Chip(131072, { stuck: 65536 }); const h = new Rom(hang, 50); await h.connect(); expect((await h.readAll(BASE, 65536)).length).toBe(65536);
  const cut = new Chip(65536, { stuck: 4096 }); const k = new Rom(cut, 50); await k.connect(); await expect(k.readAll(BASE, 65536)).rejects.toThrow('STM32_SILENT');
});
it('changes nothing on an STM32 when something is wrong', async () => {
  const locked = new Chip(65536, { locked: true }), l = new Rom(locked, 50); expect(await l.connect()).toBe(true); await expect(l.readAll(BASE, 65536)).rejects.toThrow('READ_PROTECTED'); await expect(l.writeAll(BASE, program(500))).rejects.toThrow('READ_PROTECTED'); expect(locked.erased).toBe(false); expect(locked.log).not.toContain(0x92);
  const c = new Chip(65536), r = new Rom(c, 50); await r.connect(); await expect(r.writeAll(BASE, Buffer.alloc(500, 7))).rejects.toThrow('STM32_NOT_PROGRAM'); await expect(r.writeAll(BASE, program(70000))).rejects.toThrow('STM32_SMALLER'); expect(c.erased).toBe(false);
  const bad = new Chip(65536, { noise: 512 }), b = new Rom(bad, 50); await b.connect(); await expect(b.writeAll(BASE, program(5000))).rejects.toThrow('STM32_VERIFY');
  for (const o of [{ dead: true }, { talks: 'Nem: 40\r\n' }, { talks: 'y' }]) expect(await new Rom(new Chip(1024, o), 20).connect()).toBe(false);
  expect(isProgram(program(50))).toBe(true); expect(isProgram(Buffer.from(':10000000', 'latin1'))).toBe(false);
});
it('chooses the way into an STM32', async () => {
  const w = dir('stm'), f = path.join(w, 'a.bin'), chip = new Chip(65536); program(3000).copy(chip.flash); const tried: string[] = [], log = () => {}, list = 'Found DFU: [0483:df11] ver=2200, devnum=5, cfg=1, intf=0, path="1-1", alt=0, name="@Internal Flash  /0x08000000/04*016Kg,01*064Kg,07*128Kg", serial="X"\n';
  const o = (usb: string, dfu = false) => ({ port: 'COM7', usb, base: BASE, known: 65536, dfu: dfu ? 'dfu-util' : undefined, probe: async () => { tried.push('probe'); throw new Error('PROBE_MISSING'); }, run: async (_e: string, a: string[], l: (t: string, e: boolean) => void) => { if (a[0] === '-l') l(list, false); else { tried.push(a.join(' ')); if (a.includes('-U')) fs.writeFileSync(a.at(-1)!, chip.flash); } }, find: async () => { tried.push('serial'); const rom = new Rom(chip, 50); await rom.connect(); return { rom, link: chip }; } });
  await stm32(o('0x0403:0x6001'), 'read', f, log, w, fs); expect(tried).toEqual(['serial']); expect(fs.readFileSync(f).equals(chip.flash)).toBe(true);
  tried.length = 0; await expect(stm32(o('0x0483:0x5740'), 'read', f, log, w, fs)).rejects.toThrow('STM32_HOW'); expect(tried).toEqual(['probe']); // The port of the program itself.
  tried.length = 0; await expect(stm32(o('0x0483:0x374B'), 'read', f, log, w, fs)).rejects.toThrow('STM32_HOW'); expect(tried).toEqual(['probe']);
  tried.length = 0; await stm32(o('', true), 'read', f, log, w, fs); expect(tried).toEqual([`-d 0483:df11 -a 0 -s 0x8000000:1048576 -U ${f}`]); expect(dfuFlash(list)).toEqual({ alt: 0, base: BASE, size: 1 << 20 }); expect(dfuFlash('nothing')).toBeUndefined();
});
it('reads through a probe what lies in memory, whatever the chip', async () => {
  const w = dir('swd'), f = path.join(w, 'x.bin'), seen: string[] = [], r = route({ 'build.mcu': 'cortex-m4', 'build.variant': 'something_new' }); expect(r).toMatchObject({ ways: ['uf2', 'probe'], core: 'arm' });
  const run = (hit: string, end: number) => async (_e: string, a: string[], log: (t: string, e: boolean) => void, cwd?: string) => { const t = fs.readFileSync(a.at(-1)!, 'latin1'), ad = /interface\/([\w-]+)/.exec(t)![1]; seen.push(ad); if (ad !== hit) { log(ad === 'jlink' ? 'Error: No J-Link device found' : ad === 'cmsis-dap' ? 'Error: unable to find a matching CMSIS-DAP device' : 'Error: open failed', true); throw new Error('1'); } for (let i = 0; i < end; i++) fs.writeFileSync(path.join(cwd!, `part${String(i).padStart(5, '0')}.bin`), Buffer.alloc(1024, i + 1)); };
  await probe({ exe: 'openocd', route: r, known: 65536, run: run('jlink', 3) }, 'read', f, () => {}, w); expect(seen).toEqual(['cmsis-dap', 'stlink', 'jlink']); expect(fs.readFileSync(f).length).toBe(3072); expect(fs.readFileSync(f)[2048]).toBe(3);
  await expect(probe({ exe: 'openocd', route: r, known: 65536, run: run('jlink', 0) }, 'read', f, () => {}, w)).rejects.toThrow('READ_PROTECTED');
  await expect(probe({ exe: 'openocd', route: r, known: 65536, run: run('none', 0) }, 'read', f, () => {}, w)).rejects.toThrow('PROBE_MISSING'); await expect(probe({ exe: 'openocd', route: r, known: 0, run: run('jlink', 1) }, 'write', f, () => {}, w)).rejects.toThrow('PROBE_NO_WRITE');
  expect([0, 1000, 65536, 983040, 1 << 20]).toEqual([0, 1000, 65536, 983040, 1 << 20]); expect([0, 1000, 65536, 983040].map(span)).toEqual([1 << 20, 16384, 65536, 1 << 20]);
  const s = script({ route: { ...r, target: 'nrf52' }, adapter: 'stlink', what: 'write', file: 'C:\\a b\\c.bin', known: 0 }); expect(s).toContain('flash write_image erase {C:/a b/c.bin} 0x0 bin'); expect(script({ route: r, adapter: 'stlink', what: 'read', file: 'x', known: 65536 })).not.toMatch(/erase|write/);
});
it('copies the whole flash of an STM32, also when the picked board names less', async () => {
  const w = dir('swd128'), f = path.join(w, 'x.bin'), r = route({ 'build.mcu': 'cortex-m3', 'build.board': 'BLUEPILL_F103C8', 'build.product_line': 'STM32F103xB' }); expect(r).toMatchObject({ target: 'stm32f1x', base: 0x08000000 });
  const run = (kb: number, parts: number, fill: (i: number) => number) => async (_e: string, a: string[], log: (t: string, e: boolean) => void, cwd?: string) => { if (!/interface\/stlink/.test(fs.readFileSync(a.at(-1)!, 'latin1'))) { log('Error: open failed', true); throw new Error('1'); } if (kb) log(`flash size ${kb} KB\n`, false); for (let i = 0; i < parts; i++) fs.writeFileSync(path.join(cwd!, `part${String(i).padStart(5, '0')}.bin`), Buffer.alloc(1024, fill(i))); };
  const read = async (kb: number, parts: number, fill: (i: number) => number) => { await probe({ exe: 'openocd', route: r, known: 65536, run: run(kb, parts, fill) }, 'read', f, () => {}, w); return fs.readFileSync(f).length; };
  expect(await read(128, 128, () => 1)).toBe(131072); expect(await read(64, 128, (i) => (i < 100 ? 1 : 255))).toBe(102400); expect(await read(64, 128, (i) => (i < 20 ? 1 : 255))).toBe(65536); expect(await read(0, 32, () => 1)).toBe(32768);
  await expect(read(128, 50, () => 1)).rejects.toThrow('STM32_SILENT'); // The cable came off half way.
});
it('finds the memory of a program', () => {
  expect(r3('cortex-m7', { 'upload.address': '0x08040000' })).toMatchObject({ base: 0x08000000 }); expect(r3('cortex-m7', { 'upload.address': '0x08040000' }).ask).toBeUndefined(); expect(r3('cortex-m3', { 'upload.tool': 'bossac' })).toMatchObject({ ways: ['bossac', 'uf2', 'probe'], base: 0x80000 });
  expect(r3('cortex-m0', { 'runtime.platform.path': 'C:\\Users\\stm32\\packages\\Foo\\hardware\\nrf51\\1.0' })).toMatchObject({ target: 'nrf51' }); expect(r3('atmega328p', { 'upload.tool': 'avrdude' }).ways).toEqual(['isp']);
  expect(script({ route: r3('cortex-m4'), adapter: 'jlink', what: 'read', file: 'x', known: 65536 })).toContain('0xE000ED08');
});
const r3 = (mcu: string, p: Record<string, string> = {}) => route({ 'build.mcu': mcu, ...p });
it('takes the flash and the Python files from the drive of a board', async () => {
  const d = dir('FTHR840BOOT'); expect(uf2Drive([path.join(tmp, 'none'), d])).toBeUndefined(); fs.writeFileSync(path.join(d, 'INFO_UF2.TXT'), 'UF2 Bootloader 0.6.1\r\nModel: Feather\r\nBoard-ID: nRF52840-Feather-revD\r\n');
  const block = (at: number, b: number) => { const x = Buffer.alloc(512); x.writeUInt32LE(0x0a324655, 0); x.writeUInt32LE(0x9e5d5157, 4); x.writeUInt32LE(at, 12); x.writeUInt32LE(256, 16); x.fill(b, 32, 288); return x; };
  fs.writeFileSync(path.join(d, 'CURRENT.UF2'), Buffer.concat([block(0x26000, 5), block(0x26100, 6)])); const props = { 'build.mcu': 'cortex-m4', 'upload.tool.default': 'nrfutil', 'build.variant': 'feather_nrf52840_express' };
  const store = path.join(tmp, 'keep', 'store'), build = dir('nrfbuild'); fs.mkdirSync(path.dirname(store), { recursive: true }); fs.writeFileSync(path.join(build, 'A.ino.uf2'), fs.readFileSync(path.join(d, 'CURRENT.UF2'))); remember(store, build, { name: 'A', fqbn: '', time: 1, files: { 'A.ino': 'x' } });
  const py = dir('CIRCUITPY'); fs.mkdirSync(path.join(py, 'lib')); fs.writeFileSync(path.join(py, 'boot_out.txt'), 'Adafruit CircuitPython 9.2.1 on 2026-01-01'); fs.writeFileSync(path.join(py, 'code.py'), 'print("ışık")'); fs.writeFileSync(path.join(py, 'lib/a.mpy'), 'M');
  const r = await readBoard({ props, port: '', plan: async () => readPlan(props, { port: '', drives: [d] }), store, to: path.join(tmp, 'out1'), board: 'x', log: () => {}, drives: [d, py] });
  expect(r).toMatchObject({ total: 0x26200, kind: 'remembered', source: { name: 'A' }, python: { files: 3 } }); expect(fs.readFileSync(path.join(tmp, 'out1/python/code.py'), 'utf8')).toBe('print("ışık")'); expect(uf2ToBin(Buffer.concat([block(0x10ffff00, 1), block(0x10000000, 2)])).length).toBe(256);
  // No probe, no drive with the flash: the files are given all the same, and without them the reason.
  const bad = { props, port: '', plan: async () => { throw new Error('READ_DRIVE'); }, store, board: 'x', log: () => {} }; expect(await readBoard({ ...bad, to: path.join(tmp, 'out2'), drives: [py] })).toMatchObject({ size: 0, python: { files: 3 } }); await expect(readBoard({ ...bad, to: path.join(tmp, 'out3'), drives: [] })).rejects.toThrow('READ_DRIVE'); expect(circuitPython(path.join(tmp, 'o'), [d])).toBe(0);
  await runSteps(readPlan(props, { port: '', drives: [d] }).write(path.join(d, 'CURRENT.UF2')), () => {}, tmp); expect(fs.existsSync(path.join(d, 'program.uf2'))).toBe(true); void attach; void recall;
});
it('waits for the bootloader at its new port', async () => {
  let n = 0; const opened: string[] = [], open = async (p: string) => { opened.push(p); };
  expect(await touch('COM5', true, async () => (++n < 3 ? ['COM5'] : n < 4 ? [] : ['COM8']), open)).toBe('COM8'); expect(opened).toEqual(['COM5']);
  expect(await touch('COM5', false, async () => ['COM5'], open)).toBe('COM5'); n = 0; expect(await touch('COM5', true, async () => (++n === 3 ? [] : ['COM5']), open)).toBe('COM5');
});
it('a MicroPython answer that is cut or wrong is not taken', async () => {
  const board = (answer: string): Link => { let out = ''; return { write: async (d) => { const s = d.toString('latin1'); if (s === '\r\x01') out += '\r\nraw REPL; CTRL-B to exit\r\n>'; if (s === '\x04') out += answer; }, read: async (n) => { const r = out.slice(0, n); out = out.slice(n); if (!r) await new Promise((ok) => setTimeout(ok, 5)); return Buffer.from(r, 'latin1'); }, clear: () => { out = ''; }, close: async () => {} }; }, h = (s: string) => Buffer.from(s).toString('hex');
  expect(await microPython(board(`OKF 5 ${h('/main.py')}\r\n${h('ab')}\r\n${h('c\x04>')}\r\nF 0 ${h('/lib/x.py')}\r\nEND\r\n\x04\x04>`), dir('mp1'))).toBe(2); expect(fs.readFileSync(path.join(tmp, 'mp1/main.py'), 'latin1')).toBe('abc\x04>');
  await expect(microPython(board(`OKF 9 ${h('/main.py')}\r\n${h('ab')}\r\nEND\r\n\x04\x04>`), dir('mp2'))).rejects.toThrow('PYTHON_READ'); await expect(microPython(board('OK\x04Traceback\x04>'), dir('mp3'))).rejects.toThrow('PYTHON_READ');
  expect(await microPython(board(`OKF 1 ${h('/../../evil.py')}\r\n${h('x')}\r\nEND\r\n\x04\x04>`), dir('mp4'))).toBe(0); expect(fs.existsSync(path.join(tmp, 'evil.py'))).toBe(false);
}, 20000);
it('knows the settings of a programmer', () => {
  const f = path.join(tmp, 'programmers.txt'); fs.writeFileSync(f, 'usbasp.name=USBasp\nusbasp.program.protocol=usbasp\nusbasp.program.extra_params=-Pusb\narduinoasisp.program.protocol=stk500v1\narduinoasisp.program.speed=19200\narduinoasisp.program.extra_params=-P{serial.port} -b{program.speed}\n');
  const av = dir('avrdude/bin'); fs.writeFileSync(path.join(av, 'avrdude.exe'), ''); const p = { 'build.mcu': 'attiny85', 'upload.tool.default': 'avrdude', 'upload.protocol': 'micronucleus', 'tools.avrdude.path': path.dirname(av) }, args = (id: string, port = 'COM9') => (readPlan(p, { port, programmer: programmerProps([path.join(tmp, 'no'), f], id) }).read('C:/t/p.hex')[0] as { args: string[] }).args.join(' ');
  expect(args('usbasp')).toBe('-p attiny85 -c usbasp -Pusb -U flash:r:p.hex:i'); expect(args('arduino:arduinoasisp')).toBe('-p attiny85 -c stk500v1 -PCOM9 -b19200 -U flash:r:p.hex:i'); expect(() => args('arduinoasisp', '')).toThrow('READ_NO_PORT'); expect(() => readPlan(p, { port: 'COM9' })).toThrow('READ_ISP');
});
it('reads PIC32 boards whole and MSP430 boards with a driver the tool knows', () => {
  const t = dir('pic'); fs.writeFileSync(path.join(t, 'pic32prog.exe'), ''); fs.writeFileSync(path.join(t, 'mspdebug.exe'), ''); const pic = (mcu: string, more: Record<string, string> = {}, port = 'COM9') => (readPlan({ 'build.mcu': mcu, 'upload.speed': '115200', 'tools.pic32prog.path': t, ...more }, { port }).read('C:/t/p.bin')[0] as { args: string[] }).args.join(' ');
  expect(pic('32MX795F512L')).toBe('-d COM9 -b 115200 -r C:/t/p.bin 0x9d000000 524288'); expect(pic('32MZ2048EFG100')).toContain(' 2097152'); expect(() => pic('32MX250F128D', {}, '')).toThrow('READ_NO_PORT'); expect(pic('32MZ0512EFE064', { 'upload.tool': 'pic32prog-hid', 'usb.protocol': 'hid', 'usb.vid': '0x04D8', 'usb.pid': '0x0F00' }, '')).toBe('-d hid:0x04D8:0x0F00 -r C:/t/p.bin 0x9d000000 524288');
  expect(readPlan({ 'build.mcu': 'msp430g2553', 'upload.protocol': 'dslite', 'upload.maximum_size': '16384', 'runtime.tools.mspdebug.path': t }, { port: '' }).start).toBe(0xc000);
});
it.skipIf(!process.env.PINMIRA_MSPDEBUG)('says so when no LaunchPad is connected', async () => { const p = readPlan({ 'build.mcu': 'msp430g2553', 'upload.protocol': 'rf2500', 'upload.maximum_size': '16384', 'runtime.tools.mspdebug.path': process.env.PINMIRA_MSPDEBUG! }, { port: '' }), w = dir('msp'), f = path.join(w, 'program.hex'); await expect(runSteps(p.read(f), () => {}, w)).rejects.toThrow('READ_LAUNCHPAD'); fs.writeFileSync(f, ':00000001FF\n'); await expect(runSteps(p.write(f), () => {}, w)).rejects.toThrow('No unused FET'); });
it.skipIf(!process.env.PINMIRA_ONLINE)('gets the tool for probes and it runs', async () => { const none = dir('nopack'), t = dir('tools'), x = await openocd(none, t, (u, i) => fetch(u, i)); expect(fs.existsSync(path.join(x.dir, 'target/swj-dp.tcl'))).toBe(true); expect(Object.keys(FILES)).toHaveLength(5); const { run } = await import('../src/main/fsimage'); let said = ''; await expect(probe({ ...x, route: route({ 'build.mcu': 'cortex-m4' }), known: 65536, run }, 'read', path.join(tmp, 'n.bin'), (l) => { said += l; }, dir('probing'))).rejects.toThrow('PROBE_MISSING'); expect(said).toBe(''); await expect(openocd(none, dir('tools2'), async () => new Response('x'))).rejects.toThrow('PROBE_TOOL'); }, 300000);

// The definition files of all published packages.
const defs = process.env.PINMIRA_BOARDS;
it.skipIf(!defs)('has a way for the published boards', () => {
  const rows: string[] = [], sum: Record<string, number> = {}, without: Record<string, number> = {}; let all = 0;
  const parse = (f: string) => { const o: Record<string, string> = {}; if (fs.existsSync(f)) for (const l of fs.readFileSync(f, 'utf8').split(/\r?\n/)) { const i = l.indexOf('='); if (i > 0 && !l.trim().startsWith('#')) o[l.slice(0, i).trim()] = l.slice(i + 1).trim(); } return o; };
  for (const d of fs.readdirSync(defs!).sort()) {
    const b = parse(path.join(defs!, d, 'boards.txt')), general = parse(path.join(defs!, d, 'platform.txt')), ids = Object.keys(b).filter((k) => /^[^.]+\.name$/.test(k)).map((k) => k.slice(0, -5)), count: Record<string, number> = {};
    for (const id of ids) {
      const p: Record<string, string> = { ...general, platform: d }, first = new Map<string, string>();
      for (const [k, v] of Object.entries(b)) if (k.startsWith(id + '.')) { const r = k.slice(id.length + 1), m = /^menu\.([^.]+)\.([^.]+)(?:\.(.+))?$/.exec(r); if (!m) p[r] = v; else { if (!first.has(m[1])) first.set(m[1], m[2]); if (first.get(m[1]) === m[2] && m[3]) p[m[3]] = v; } }
      const w = route(p), key = w.ways.join('>'); count[key + (w.target ? '' : w.core === 'arm' && w.ways.includes('probe') ? '*' : '')] = (count[key + (w.target ? '' : w.core === 'arm' && w.ways.includes('probe') ? '*' : '')] ?? 0) + 1; all++; for (const x of [w.ways[0]] as Way[]) sum[x] = (sum[x] ?? 0) + 1; if (w.ways[0] === 'none') without[`${d} ${p['build.mcu']} ${p['upload.tool'] ?? p['upload.tool.default']} ${w.why}`] = (without[`${d} ${p['build.mcu']} ${p['upload.tool'] ?? p['upload.tool.default']} ${w.why}`] ?? 0) + 1;
    }
    rows.push(`${d}\t${ids.length}\t${Object.entries(count).map(([k, n]) => `${k}(${n})`).join(' ')}`);
  }
  const text = [`boards ${all}`, ...Object.entries(sum).map(([k, n]) => `${k}\t${n}`), '', 'NO WAY', ...Object.entries(without).map(([k, n]) => `${n}\t${k}`), '', ...rows].join('\n'); if (process.env.PINMIRA_BOARDS_OUT) fs.writeFileSync(process.env.PINMIRA_BOARDS_OUT, text + '\n');
  expect(all).toBeGreaterThan(300); expect(sum.none / all).toBeLessThan(0.08);
}, 120000);
