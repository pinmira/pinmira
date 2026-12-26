// Builds the code of every lesson in both languages for the Uno and runs it in the simulator for five seconds.
// Usage: PINMIRA_E2E=<folder> node lessons.mjs [parts of ids, separated by commas]
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { build } from 'vite';
import { runPico } from './pico-run.mjs';
const app = path.resolve(import.meta.dirname, '../..'), root = process.env.PINMIRA_E2E, only = process.argv[2] ?? ''; if (!root) { console.error('Set PINMIRA_E2E.'); process.exit(2); }
const work = path.join(root, 'work', 'lessons'), js = path.join(work, 'js-' + process.pid), dir = path.join(app, 'resources/lessons');
await build({ root: app, logLevel: 'error', configFile: false, build: { outDir: js, emptyOutDir: true, lib: { entry: { lessons: path.join(app, 'src/shared/lessons.ts'), avr: path.join(app, 'src/shared/avr.ts') }, formats: ['es'] } } });
const load = (n) => import('file:///' + path.join(js, fs.readdirSync(js).find((f) => f.startsWith(n))).replace(/\\/g, '/')), { parseLesson } = await load('lessons'), { Avr } = await load('avr');
const cli = (args) => new Promise((ok) => execFile(path.join(app, 'resources/bin/arduino-cli.exe'), args, { env: { ...process.env, ARDUINO_DIRECTORIES_DATA: path.join(root, 'data'), ARDUINO_DIRECTORIES_USER: path.join(root, 'work', 'examples-user') }, maxBuffer: 1e8 }, (e, o, err) => ok({ ok: !e, text: o + err })));
const flat = (x) => x.flatMap((b) => (b.type === 'deep' ? flat(b.blocks) : [b])); let failed = 0, n = 0;
for (const f of fs.readdirSync(dir).filter((x) => x.endsWith('.les') && only.split(',').some((o) => x.startsWith(o.trim()))).sort()) for (const lang of ['tr', 'en']) {
  const l = parseLesson(f.slice(0, -4), fs.readFileSync(path.join(dir, f), 'utf8'), lang);
  for (const [i, b] of flat(l.blocks).filter((x) => x.type === 'run').entries()) {
    // One folder and one name for all: the engine then builds the core of the board only once.
    const name = 'Ders_' + process.pid, s = path.join(work, name), out = path.join(work, 'build', name);
    if (b.python) { // MicroPython: on the simulated Pico, the buttons pressed every other half second.
      n++; const r = await runPico({ 'main.py': b.code }, { inputs: Object.fromEntries(b.inputs.map((x) => [x, x[0] === 'A' ? 1.65 : 1])), say: 'led 1\r5\r', play: (set, t) => b.inputs.forEach((x) => set(x, x[0] === 'A' ? Math.min(3.3, t * 0.6) : Math.floor(t * 2) % 2 === 0)) }), ok = !r.error && (r.text.trim() || r.on.length);
      if (!ok) { failed++; console.log('FAIL', f, lang, 'python', r.error.replace(/\s+/g, ' ').slice(-300) || 'NOTHING'); } else if (lang === 'en') console.log('OK  ', f, i, 'python', (r.text.replace(/\r?\n/g, ' | ')).slice(0, 160), r.on.join(' ')); continue;
    }
    fs.mkdirSync(s, { recursive: true }); fs.writeFileSync(path.join(s, name + '.ino'), b.code); n++;
    const r = await cli(['compile', '-b', 'arduino:avr:uno', '--warnings', 'all', '--build-path', out, s]), bad = r.text.split('\n').filter((x) => x.includes(name) && /warning:|error:/.test(x)); let note = '';
    if (r.ok) { const a = new Avr(fs.readFileSync(path.join(out, name + '.ino.hex'), 'utf8')); let t = ''; const on = new Set(); a.onSerial = (c) => { t += String.fromCharCode(c); }; for (const x of b.inputs) x[0] === 'A' ? a.setAnalog(Number(x.slice(1)), 2.5) : a.setPin(Number(x.slice(1)), true); a.run(500); for (const c of '5\nled 1\n') a.send(new Uint8Array([c.charCodeAt(0)])); for (let k = 0; k < 9; k++) { for (const x of b.inputs) x[0] === 'A' ? a.setAnalog(Number(x.slice(1)), k * 0.5) : a.setPin(Number(x.slice(1)), k % 2 === 1); a.run(500); a.pins().forEach((p) => p.mode === 'out' && p.duty > 0 && on.add(p.name)); } note = Buffer.from(t, 'latin1').toString('utf8').replace(/\r?\n/g, ' | ').slice(0, 150) + (on.size ? ` [${[...on].join(' ')}]` : ''); if (!note) note = 'NOTHING HAPPENS'; }
    if (!r.ok || bad.length || note.startsWith('NOTHING')) { failed++; console.log('FAIL', f, lang, bad.slice(0, 3).join(' ; ').slice(0, 500) || (r.ok ? '' : (r.text.match(/.*error.*/gi) ?? []).slice(0, 3).join(' ; ').slice(0, 400) || r.text.slice(-300)), note); } else if (lang === 'en') console.log('OK  ', f, i, note);
  }
}
for (const d of [js, path.join(work, 'Ders_' + process.pid), path.join(work, 'build', 'Ders_' + process.pid)]) fs.rmSync(d, { recursive: true, force: true }); console.log(`${n} programs, ${failed} with problems`); process.exit(failed ? 1 : 0);
