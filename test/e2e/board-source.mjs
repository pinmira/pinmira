// Proves on a real Nano that the source comes back from the board. Writes a test program and restores the backup.
// Usage: PINMIRA_E2E=<folder> node board-source.mjs <screenshot dir> COM5 <backup.hex>   (needs the permission of the owner)
import { _electron } from 'playwright-core';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, port, backup] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'kaynak'), profile = path.join(work, 'profile'), S = path.join(work, 'Isik_Deneme'), fqbn = 'arduino:avr:nano:cpu=atmega328old';
if (!fs.existsSync(backup)) throw new Error('no backup'); fs.mkdirSync(shots, { recursive: true }); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(path.join(work, 'user')); fs.mkdirSync(S);
const ino = '// Işık denemesi: ğüşiöç\n#include "ayar.h"\nvoid setup() {\n  pinMode(LED_BUILTIN, OUTPUT);\n  Serial.begin(9600);\n  Serial.println("kart kaynak denemesi");\n}\nvoid loop() {\n  digitalWrite(LED_BUILTIN, millis() / SURE % 2);\n}\n', h = '#pragma once\nconst int SURE = 300; // yarım ışık\n'; fs.writeFileSync(path.join(S, 'Isik_Deneme.ino'), ino); fs.writeFileSync(path.join(S, 'ayar.h'), h);
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [S], attachSource: true, codeCheck: false, boards: { [S]: { fqbn, port, programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(work, 'user') } }), w = await app.firstWindow(), call = (n, ...a) => w.evaluate(([n, a]) => window.ide.call(n, ...a), [n, a]), say = (...x) => console.log(new Date().toTimeString().slice(0, 8), ...x);
await w.getByText('Motor hazır').waitFor({ timeout: 300000 });
const p = (await call('boards.ports')).find((x) => x.address === port); if (!p || !/0403/i.test(p.properties.vid ?? '')) throw new Error(`${port} is not the Nano: ${JSON.stringify(p?.properties)}`);
const bin = (f) => { const m = Buffer.alloc(32768, 255); for (const l of fs.readFileSync(f, 'latin1').split(/\r?\n/)) if (l[0] === ':' && l.slice(7, 9) === '00') { const b = Buffer.from(l.slice(1), 'hex'); b.copy(m, b.readUInt16BE(1), 4, 4 + b[0]); } return m; }, hash = (d) => crypto.createHash('sha256').update(d).digest('hex').slice(0, 16), read = async () => call('chip.read', { fqbn, port, sketch: S, programmer: '' });
let failed = 0; const check = (ok, t) => { if (!ok) failed++; say(ok ? 'OK  ' : 'FAIL', t); }, first = await read(); check(bin(first.file).equals(bin(backup)), `read through the app equals the backup (${hash(bin(first.file))})`); if (failed) { await app.close(); process.exit(1); }
try {
  const r = await call('build.compile', { sketch: S, fqbn }); check(r.ok, 'built'); if (r.ok) {
    await call('build.upload', { sketch: S, fqbn, port }); say('     uploaded'); const got = await read(); check(got.kind === 'attached' && got.source?.name === 'Isik_Deneme', `source found on the board: ${got.kind} ${got.source?.name}, ${got.source?.files} files`);
    fs.rmSync(path.join(profile, 'uploads'), { recursive: true, force: true }); // Nothing is remembered now: it must come from the chip alone.
    const back = await call('chip.source', got.file); check(fs.readFileSync(path.join(back, path.basename(back) + '.ino'), 'utf8') === ino && fs.readFileSync(path.join(back, 'ayar.h'), 'utf8') === h, 'both files are the same letter by letter, Turkish letters included');
  }
} finally {
  await app.evaluate(({ dialog }, f) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [f] }); }, first.file); await call('chip.write', { fqbn, port, sketch: S, programmer: '' }); say('     backup written'); const end = await read(); check(bin(end.file).subarray(0, 30720).equals(bin(backup).subarray(0, 30720)), `board is as before (${hash(bin(end.file))})`); check(bin(end.file).equals(bin(backup)), 'whole flash, bootloader included');
}
console.log(failed ? `${failed} FAILED` : 'ALL OK'); await app.close(); process.exit(failed ? 1 : 0);
