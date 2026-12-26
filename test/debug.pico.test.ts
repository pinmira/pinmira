// Runs the real debugger client against the real GDB and a simulated Pico (rp2040js).
// Needs PINMIRA_PICO_BUILD (build folder of fixtures/PicoDebug, built for debugging),
// PINMIRA_PICO_GDB (toolchain bin folder) and a built app (npm run build). Skipped otherwise.
import fs from 'node:fs';
import path from 'node:path';
import { Worker } from 'node:worker_threads';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { bootrom } from '../src/main/bootrom';
import { DebugSession } from '../src/main/debug';
import type { DebugState } from '../src/shared/api';

const { PINMIRA_PICO_BUILD: build, PINMIRA_PICO_GDB: gdb } = process.env, out = path.resolve(import.meta.dirname, '../out/main');
const sim = fs.existsSync(out) ? fs.readdirSync(out).find((f) => /^picochip.*\.js$/.test(f)) : undefined;
describe.skipIf(!build || !sim || !gdb)('debugging a simulated Pico', () => {
  let chip: Worker, port = 0;
  const s = new DebugSession(), log: string[] = [];
  let states: DebugState[] = [];
  const next = async (status: DebugState['status']) => { const end = Date.now() + 30000; while (Date.now() < end) { const i = states.findIndex((x) => x.status === status); if (i >= 0) { const r = states[i]; states = states.slice(i + 1); return r; } await new Promise((r) => setTimeout(r, 20)); } throw new Error('no state ' + status + '\n' + log.slice(-20).join('')); };
  beforeAll(async () => {
    chip = new Worker(path.join(out, sim!), { workerData: { uf2: new Uint8Array(fs.readFileSync(path.join(build!, 'PicoDebug.ino.uf2'))), rom: await bootrom(path.join(build!, 'rom'), (u, i) => fetch(u, i)) } });
    await new Promise<void>((ok, fail) => { chip.once('error', fail); chip.on('message', (m: { port?: number }) => { if (m.port) { port = m.port; ok(); } }); });
    s.on('state', (x) => states.push(x)); s.on('log', (l) => log.push(l));
  }, 30000);
  afterAll(async () => { await s.stop(); await chip.terminate(); });

  it('stops at breakpoints, steps, reads values and pauses', async () => {
    const file = 'PicoDebug.ino';
    await s.start({ executable: path.join(build!, 'PicoDebug.ino.elf'), toolchainPath: gdb!, prefix: 'arm-none-eabi', serverPath: '', scriptsDir: '', scripts: [], svd: process.env.PINMIRA_SVD ?? '' }, { points: [{ file, line: 5 }], external: `127.0.0.1:${port}`, load: false });
    let p = await next('paused');
    expect(p.frames!.slice(0, 2).map((f) => [f.name, f.line])).toEqual([['addTwo', 5], ['loop', 15]]);
    expect(p.variables!.find((v) => v.name === 'value')!.value).toBe('0');
    expect(p.registers!.some((r) => r.name === 'pc')).toBe(true);
    expect(await s.evaluate('value + 40')).toBe('40');
    // The compiler may drop the value at this point (-Og), but the caller's variables must be listed.
    expect((await s.frame(1)).map((v) => v.name)).toContain('before');
    await s.frame(0);
    await s.command('next');
    p = await next('paused');
    expect(p.frames![0].line).toBe(6);
    expect(p.variables!.find((v) => v.name === 'result')!.value).toBe('2');
    await s.command('finish');
    p = await next('paused');
    expect(p.frames![0].name).toBe('loop');
    await s.command('continue');
    p = await next('paused');
    expect(await s.evaluate('counter')).toBe('2');
    await s.breakpoints([]);
    await s.command('continue');
    await next('running');
    await new Promise((r) => setTimeout(r, 400));
    await expect(s.evaluate('counter')).rejects.toThrow('NOT_PAUSED');
    await s.command('pause');
    p = await next('paused');
    expect(Number(await s.evaluate('counter'))).toBeGreaterThan(2);
    // Adding a breakpoint while the program runs.
    await s.command('continue');
    states = [];
    await s.breakpoints([{ file, line: 16 }]);
    for (;;) { p = await next('paused'); if (p.frames![0].line === 16) break; }
    expect(p.frames![0].name).toBe('loop');
  }, 90000);

  it('shows memory and registers of the chip, changes a value and stops on a condition', async () => {
    const file = 'PicoDebug.ino'; await s.breakpoints([]);
    const c = await s.memory('counter', 4), now = Number(await s.evaluate('counter')); expect(c.address >>> 28).toBe(2); expect(Buffer.from(c.bytes).readInt32LE()).toBe(now); expect((await s.memory('0x10000000', 256)).bytes.length).toBe(256);
    await expect(s.memory('nothing_here', 4)).rejects.toThrow('DEBUG_MEMORY');
    expect(await s.assign('counter', '500', 0)).toBeInstanceOf(Array); expect(await s.evaluate('counter')).toBe('500'); await expect(s.assign('counter', '', 0)).rejects.toThrow('DEBUG_VALUE'); await expect(s.assign('counter', 'no_such', 0)).rejects.toThrow(/no_such/);
    states = []; await s.breakpoints([{ file, line: 15, condition: 'counter > 530' }]); await s.command('continue'); let p = await next('paused'); expect(p.frames![0].line).toBe(15); expect(Number(await s.evaluate('counter'))).toBe(532);
    await expect(s.breakpoints([{ file, line: 15, condition: 'no_such > 1' }])).rejects.toThrow('DEBUG_CONDITION: no_such > 1'); await s.breakpoints([]);
    const list = s.peripherals(); expect(list.map((x) => x.name)).toContain('TIMER'); if (!list.length) return;
    const t = await s.peripheral('SIO'), oe = t.find((r) => r.name === 'GPIO_OE')!; expect(oe.address).toBe(0xd0000020); expect(oe.value).toBeTypeOf('number'); expect(t.find((r) => r.name === 'FIFO_RD')).toMatchObject({ skip: 'read' }); expect(t.find((r) => r.name === 'CPUID')!.value).toBe(0);
    const u = await s.peripheral('UART0'); expect(u.find((r) => r.name === 'UARTCR')!.fields.find((f) => f.name === 'UARTEN')).toMatchObject({ low: 0, width: 1, value: 1 });
  }, 90000);
});
