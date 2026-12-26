// Starts the packaged app from a folder that has a "portable" subfolder and checks that it
// works without the source tree and writes only there. Usage: node packaged.mjs <app folder>
import { chromium } from 'playwright-core';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
const dir = path.resolve(process.argv[2]), p = path.join(dir, 'portable');
const env = Object.fromEntries(Object.entries(process.env).filter(([k]) => !k.startsWith('PINMIRA')));
// The published program refuses the debugger of Node (electronFuses), so only its window is reached.
const port = 9300 + Math.floor(Math.random() * 500), proc = spawn(path.join(dir, 'Pinmira.exe'), [`--remote-debugging-port=${port}`], { env, stdio: 'ignore' }), t = Date.now(); let app;
for (let i = 0; !app; i++) { await new Promise((r) => setTimeout(r, 500)); app = await chromium.connectOverCDP(`http://127.0.0.1:${port}`).catch((e) => { if (i > 60) throw e; }); }
let w; for (let i = 0; !w && i < 60; i++) { w = app.contexts().flatMap((c) => c.pages()).find((x) => !/^devtools/.test(x.url())); if (!w) await new Promise((r) => setTimeout(r, 500)); }
await w.locator('footer .dot.ok').first().waitFor({ timeout: 180000 });
const info = await w.evaluate(async () => ({ app: await window.ide.call('app.info'), s: await window.ide.call('settings.get'), e: await window.ide.call('engine.state') }));
console.log('engine', info.e.status, info.e.version, `${Date.now() - t} ms, portable`, info.app.portable, '|', info.s.dataDir, '|', info.s.userDir);
console.log('warnings:', (info.e.message ?? 'none').slice(0, 300));
// The checker of MicroPython is a program outside the archive and must be found from inside it.
const py = await w.evaluate(async () => [await window.ide.call('py.check', 'a.py', 'x = 1\n'), await window.ide.call('py.check', 'a.py', 'x = 1\nx = (\n'), (await window.ide.call('py.program')).length, (await window.ide.call('py.boards')).length, (await window.ide.call('learn.list')).length, (await window.ide.call('fs.examples')).length]); console.log('python:', JSON.stringify(py));
const gone = new Promise((r) => proc.once('exit', r)); await w.close(); await Promise.race([gone, new Promise((r) => setTimeout(r, 15000))]); if (proc.exitCode === null) { console.log('did not end by itself'); proc.kill(); }
console.log('written:', fs.readdirSync(p).join(', '));
const ok = info.app.portable && info.s.dataDir.startsWith(p) && info.s.userDir.startsWith(p) && info.e.status === 'ready' && py[0] === null && py[1]?.line >= 2 && py[2] > 6e5 && py[3] > 200;
console.log(ok ? 'PASSED' : 'FAILED'); process.exit(ok ? 0 : 1);
