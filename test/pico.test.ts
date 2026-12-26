// The simulated Pico with the real MicroPython. PINMIRA_MPY=<RPI_PICO….uf2>, PINMIRA_BOOTROM=<folder with the start-up code>
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { expect, it } from 'vitest';
import { bootrom } from '../src/main/bootrom';
import { Pico } from '../src/shared/pico';
import { Repl } from '../src/shared/python';

const uf2 = process.env.PINMIRA_MPY;
it.skipIf(!uf2)('runs programs, keeps files in its flash and reads back outputs', async () => {
  const p = new Pico(new Uint8Array(fs.readFileSync(uf2!)), await bootrom(process.env.PINMIRA_BOOTROM ?? path.join(os.tmpdir(), 'pinmira-rom'), (u, i) => fetch(u, i)));
  const r = new Repl({ write: (d) => p.send(d), pause: (ms) => { p.run(ms); }, now: () => p.ms }); p.onSerial = (b) => r.feed([b]);
  p.run(1500); await r.enter();
  expect(await r.exec('import os\nprint(os.listdir("/"))')).toEqual({ out: '[]\r\n', error: '' });
  expect((await r.exec('f=open("/a.py","w")\nf.write("x=5\\n")\nf.close()\nimport a\nprint(a.x, os.listdir("/"))')).out).toBe("5 ['a.py']\r\n");
  expect((await r.exec('from machine import Pin\np=Pin(15,Pin.OUT)\np.value(1)\nprint(p.value())\np.toggle()\nprint(p.value())')).out).toBe('1\r\n0\r\n');
  const e = await r.exec('print("ğü")\ndef f():\n  return 1/0\nf()\n'); expect(e.out).toBe('ğü\r\n'); expect(e.error).toContain('line 3, in f');
  const big = '# ' + 'x'.repeat(90) + '\n'; expect((await r.exec(big.repeat(300) + 'print("end")', { ms: 60000 })).out).toBe('end\r\n');
  await r.put('/lib/uzun.txt', new TextEncoder().encode('şeker\n'.repeat(700))); expect((await r.list()).files).toEqual([{ path: 'a.py', size: 4, sum: expect.any(Number) }, { path: 'lib/uzun.txt', size: 4900, sum: expect.any(Number) }]);
  expect(new TextDecoder().decode(await r.get('/lib/uzun.txt'))).toBe('şeker\n'.repeat(700)); await r.remove('/a.py'); expect((await r.list()).files.length).toBe(1);
}, 120000);
const boot = async () => { const p = new Pico(new Uint8Array(fs.readFileSync(uf2!)), await bootrom(process.env.PINMIRA_BOOTROM ?? path.join(os.tmpdir(), 'pinmira-rom'), (u, i) => fetch(u, i))), r = new Repl({ write: (d) => p.send(d), pause: (ms) => { p.run(ms); }, now: () => p.ms }); let out = ''; p.onSerial = (b) => { r.feed([b]); out += String.fromCharCode(b); }; p.run(1500); await r.enter(); return { p, r, said: () => out, clear: () => { out = ''; } }; };
it.skipIf(!uf2)('UART and PIO work beside the program', async () => {
  const { p, r } = await boot(); p.setWires([[4, 5]]);
  expect(await r.exec('from machine import UART, Pin\nimport time\nu=UART(1, 9600, tx=Pin(4), rx=Pin(5))\nprint(u.write("selam"))')).toEqual({ out: '5\r\n', error: '' });
  // More than the 32 bytes the buffer of UART0 holds must arrive, and in order.
  const long = 'abcdefghijklmnopqrstuvwxyz0123456789'.repeat(3); (p as unknown as { waiting: number[] }).waiting.push(...new TextEncoder().encode(long));
  expect((await r.exec('from machine import UART\nw=UART(0, 115200, timeout=100)\nprint(w.read())')).out).toBe(`b'${long}'\r\n`);
  const code = 'import rp2, time\nfrom machine import Pin, time_pulse_us\n@rp2.asm_pio(set_init=rp2.PIO.OUT_LOW)\ndef b():\n    wrap_target()\n    set(pins,1) [4]\n    set(pins,0) [4]\n    wrap()\ns=rp2.StateMachine(0, b, freq=10000, set_base=Pin(15))\nn=[0]\ndef c(p): n[0]+=1\nq=Pin(16, Pin.IN)\nq.irq(c, Pin.IRQ_RISING)\ns.active(1)\ntime.sleep_ms(100)\ns.active(0)\nprint(n[0])';
  p.setWires([[15, 16]]); const e = await r.exec(code); expect(e.error).toBe(''); expect(Number(e.out)).toBeGreaterThanOrEqual(98); expect(Number(e.out)).toBeLessThanOrEqual(102);
}, 120000);
it.skipIf(!uf2)('a button counts once per change, and a watchdog restarts the board', async () => {
  const { p, r, said, clear } = await boot(); await r.exec('from machine import Pin\nn=[0]\nb=Pin(14, Pin.IN, Pin.PULL_UP)\ndef f(q): n[0]+=1\nb.irq(f, Pin.IRQ_FALLING)');
  for (const v of [true, true, false, false, false, true, true, false]) { p.setPin(14, v); p.run(5); } expect((await r.exec('print(n[0])')).out).toBe('2\r\n');
  await r.put('main.py', new TextEncoder().encode('import machine\nprint("neden", machine.reset_cause()==machine.WDT_RESET, machine.Pin(14).value())\n')); p.setPin(14, false);
  await r.exec('from machine import WDT\nw=WDT(timeout=300)\nwhile True: pass', { ms: 100 }).catch(() => {}); const before = p.ms; clear(); p.run(3000); p.send(new TextEncoder().encode('\r')); p.run(200); expect(p.ms).toBeGreaterThan(before + 3000); expect(said()).toMatch(/neden True 0|>>> /); await r.enter(); expect((await r.exec('import machine\nimport time\nprint(machine.reset_cause()==machine.WDT_RESET, time.ticks_ms()<5000)')).out).toBe('True True\r\n');
}, 120000);
it.skipIf(!uf2)('sets the clock, and a few lines can use what the last program left', async () => {
  const { r } = await boot(); await r.enter(); const now = new Date(2026, 11, 25, 9, 41, 7); expect(await r.clock(now)).toBe('2026-12-25 09:41:07'); expect((await r.exec('import machine\nprint(machine.RTC().datetime()[3])')).out).toBe('4\r\n'); // Friday
  await r.fresh(); await r.exec('x = 41'); await r.leave(); await r.enter(); expect((await r.exec('x += 1\nprint(x)')).out).toBe('42\r\n'); await r.fresh(); expect((await r.exec('print(x)')).error).toContain('NameError');
}, 120000);
