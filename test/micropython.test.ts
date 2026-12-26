// The real MicroPython in the Pico simulator, with files in its flash, read by our own code.
// PINMIRA_MPY=<RPI_PICO….uf2> PINMIRA_MKLITTLEFS=<mklittlefs>
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, expect, it } from 'vitest';
import { Simulator, USBCDC } from 'rp2040js';
import { bootrom } from '../src/main/bootrom';
import { microPython } from '../src/main/boardfiles';
import { uf2ToBin } from '../src/main/readback';
import type { Link } from '../src/main/stm32';

const uf2 = process.env.PINMIRA_MPY, mkDir = process.env.PINMIRA_MKLITTLEFS, mk = mkDir && fs.statSync(mkDir).isDirectory() ? path.join(mkDir, process.platform === 'win32' ? 'mklittlefs.exe' : 'mklittlefs') : mkDir, tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-mpy-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
it.skipIf(!uf2 || !mk)('takes the files out of a running MicroPython', async () => {
  const src = path.join(tmp, 'src'), img = path.join(tmp, 'fs.bin'); fs.mkdirSync(path.join(src, 'lib'), { recursive: true });
  const files: Record<string, Buffer> = { 'main.py': Buffer.from('# ışık ğüş\nimport time\nwhile True:\n    print("calisiyor")\n    time.sleep(0.2)\n'), 'lib/a.py': Buffer.from('x = 1\n'), 'veri.bin': Buffer.from(Array.from({ length: 1000 }, (_, i) => i & 255)), 'bos.txt': Buffer.alloc(0) };
  for (const [n, d] of Object.entries(files)) fs.writeFileSync(path.join(src, n), d);
  execFileSync(mk!, ['-c', src, '-b', '4096', '-p', '256', '-s', String(1408 * 1024), img]);
  const s = new Simulator(), m = s.rp2040; m.loadBootrom(new Uint32Array((await bootrom(process.env.PINMIRA_BOOTROM ?? tmp, (u, i) => fetch(u, i))).buffer as ArrayBuffer)); m.flash.fill(255); m.flash.set(uf2ToBin(fs.readFileSync(uf2!)), 0); m.flash.set(fs.readFileSync(img), 0xa0000); m.logger = { ...m.logger, debug() {}, info() {}, warn() {}, error() {} } as typeof m.logger;
  const cdc = new USBCDC(m.usbCtrl), out: number[] = []; let ready = false; cdc.onDeviceConnected = () => { ready = true; }; cdc.onSerialData = (d) => { out.push(...d); }; m.core.PC = 0x10000000; s.execute();
  const wait = async (f: () => boolean, ms: number) => { const e = Date.now() + ms; while (!f() && Date.now() < e) await new Promise((ok) => setTimeout(ok, 10)); return f(); };
  expect(await wait(() => ready, 60000), 'USB comes up').toBe(true); expect(await wait(() => Buffer.from(out).toString().includes('calisiyor'), 60000), 'program runs').toBe(true);
  const link: Link = { write: async (d) => { for (const b of d) cdc.sendSerialByte(b); }, read: async (n, ms) => { await wait(() => out.length >= n, ms); return Buffer.from(out.splice(0, n)); }, clear: () => { out.length = 0; }, close: async () => {} };
  const to = path.join(tmp, 'out'); expect(await microPython(link, to)).toBe(4); for (const [n, d] of Object.entries(files)) expect(fs.readFileSync(path.join(to, n)).equals(d), n).toBe(true);
  out.length = 0; expect(await wait(() => Buffer.from(out).toString().includes('calisiyor'), 60000), 'program runs again').toBe(true); s.stop();
}, 300000);
