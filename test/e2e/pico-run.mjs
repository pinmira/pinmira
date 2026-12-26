// Runs a MicroPython program on the simulated Pico, for the checks of lessons, examples and reference.
// Alone: node pico-run.mjs <main.py> [seconds] [GP14=0 A0=1.2 ...]   prints what the program prints; other .py files beside it go along.
import fs from 'node:fs';
import path from 'node:path';
import { build } from 'vite';
const app = path.resolve(import.meta.dirname, '../..'), rom = process.env.PINMIRA_BOOTROM ?? '';
let kit;
async function load() {
  if (kit) return kit; const out = path.join(process.env.TEMP ?? '/tmp', 'pinmira-pico-run-' + process.pid);
  await build({ root: app, logLevel: 'error', configFile: false, build: { outDir: out, emptyOutDir: true, lib: { entry: { pico: path.join(app, 'src/shared/pico.ts'), python: path.join(app, 'src/shared/python.ts'), chip: path.join(app, 'src/shared/chip.ts') }, formats: ['es'] } } });
  const get = (n) => import('file:///' + path.join(out, fs.readdirSync(out).find((f) => f.startsWith(n))).replace(/\\/g, '/')); kit = { ...await get('pico'), ...await get('python'), ...await get('chip') }; fs.rmSync(out, { recursive: true, force: true }); return kit;
}
/** `play` moves the buttons and voltages while the program runs: play(set, second). Result: text, error report, pins that were driven high. */
export async function runPico(files, { seconds = 5, inputs = {}, play, say } = {}) {
  const { Pico, Repl, pinNumber } = await load(), p = new Pico(new Uint8Array(fs.readFileSync(path.join(app, 'resources/micropython/RPI_PICO.uf2'))), new Uint8Array(fs.readFileSync(path.join(rom, 'rp2040-bootrom-b1.bin'))));
  const set = (n, v) => (n.startsWith('A') ? p.setAnalog(Number(n.slice(1)), v) : p.setPin(pinNumber(n), !!v)), on = new Set(); let text = '', stop = Infinity, sent = false;
  const r = new Repl({ write: (d) => p.send(d), now: () => p.ms, pause: (ms) => { p.run(ms); if (p.ms > stop) throw new Error('TIME'); const s = seconds - (stop - p.ms) / 1000; if (play && s >= 0) play(set, s); if (say && !sent && s > 0.5) { sent = true; p.send(new TextEncoder().encode(say)); } if (s >= 0) for (const x of p.pins()) if (x.mode === 'out' && x.duty > 0) on.add(x.name); } });
  p.onSerial = (b) => r.feed([b]); p.run(1200); await r.enter(); for (const [n, d] of Object.entries(files)) await r.put(n, typeof d === 'string' ? new TextEncoder().encode(d) : d);
  for (const [n, v] of Object.entries(inputs)) set(n, v); stop = p.ms + seconds * 1000; let error = '', ended = true;
  const got = []; try { error = (await r.exec("execfile('main.py')", { ms: 0, out: (d) => got.push(...d) })).error; } catch (e) { if (e.message !== 'TIME') throw e; ended = false; }
  text = new TextDecoder().decode(Uint8Array.from(got)); return { text, error, ended, on: [...on] };
}
if (process.argv[1] && path.resolve(process.argv[1]) === import.meta.filename) {
  const main = process.argv[2], dir = path.dirname(main), files = Object.fromEntries(fs.readdirSync(dir).filter((f) => f.endsWith('.py') && f !== path.basename(main)).map((f) => [f, fs.readFileSync(path.join(dir, f))])); files['main.py'] = fs.readFileSync(main);
  const r = await runPico(files, { seconds: Number(process.argv[3] ?? 5), inputs: Object.fromEntries(process.argv.slice(4).map((x) => { const [n, v] = x.split('='); return [n, Number(v)]; })) }); console.log(r.text + (r.error ? '\n' + r.error : '') + `\n-- ${r.ended ? 'ended' : 'still running'}; pins high: ${r.on.join(' ') || 'none'}`); process.exit(r.error ? 1 : 0);
}
