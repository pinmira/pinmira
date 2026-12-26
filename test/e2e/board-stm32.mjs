// Tries an STM32 behind an ST-Link through the app: read, upload, look inside, restore the backup.
// Usage: PINMIRA_E2E=<folder> node board-stm32.mjs <screenshot dir> <backup.bin>   (needs the permission of the owner; the backup must be the whole flash)
import { _electron } from 'playwright-core';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, backup] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'stmkart'), profile = path.join(work, 'profile'), S = path.join(work, 'Sayac_Deneme'), fqbn = process.env.FQBN ?? 'STMicroelectronics:stm32:GenF1:pnum=BLUEPILL_F103C8,upload_method=OpenOCDSTLink';
const want = fs.readFileSync(backup); fs.mkdirSync(shots, { recursive: true }); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true }); fs.mkdirSync(path.join(work, 'user')); fs.mkdirSync(S);
fs.writeFileSync(path.join(S, 'Sayac_Deneme.ino'), 'volatile int counter = 0;\n\nint twice(int x) {\n  int result = x * 2;\n  return result;\n}\n\nvoid setup() {\n  pinMode(PC13, OUTPUT);\n}\n\nvoid loop() {\n  counter = counter + 1;\n  digitalWrite(PC13, counter % 2);\n  volatile int y = twice(counter);\n  delay(100);\n}\n');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'en', recent: [S], codeCheck: false, boards: { [S]: { fqbn, port: '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(work, 'user') } }), w = await app.firstWindow(), call = (n, ...a) => w.evaluate(([n, a]) => window.ide.call(n, ...a), [n, a]);
await app.evaluate(({ app: a }, d) => a.setPath('documents', d), work);
let failed = 0; const say = (...x) => console.log(new Date().toTimeString().slice(0, 8), ...x), check = (ok, t) => { if (!ok) failed++; say(ok ? 'OK  ' : 'FAIL', t); return ok; }, hash = (d) => crypto.createHash('sha256').update(d).digest('hex').slice(0, 16), shot = (n) => w.screenshot({ path: path.join(shots, n + '.png') });
const at = { fqbn, port: '', sketch: S, programmer: '' }, log = async () => (await w.locator('.out').innerText().catch(() => '')).slice(-700);
await w.locator('footer .dot.ok').first().waitFor({ timeout: 300000 }); await w.locator('.recent').first().click(); await w.locator('.dock .chip').waitFor({ timeout: 60000 }); await w.waitForTimeout(1500);
const read = async () => { const r = await call('chip.read', at); const d = fs.readFileSync(r.file); return { ...r, file_: d.length, data: Buffer.concat([d, Buffer.alloc(Math.max(0, want.length - d.length), 255)]) }; /* The app leaves out the empty end. */ };
const first = await read().catch((e) => say('read:', e.message)); if (!first || !check(first.data.equals(want), `read through the app equals the backup: ${first?.file_} bytes ${first && hash(first.data)}`)) { say(await log()); await app.close(); process.exit(1); }
if (process.env.READ) { await app.close(); process.exit(0); }
let written = false;
try {
  const r = await call('build.compile', { sketch: S, fqbn }); if (!check(r.ok, 'built ' + (r.error ?? ''))) throw new Error('build');
  written = true; const t = Date.now(); const up = await call('build.upload', { sketch: S, fqbn, port: '' }).then(() => true, (e) => e.message); check(up === true, `uploaded in ${((Date.now() - t) / 1000).toFixed(1)} s ${up === true ? '' : up}`); if (up !== true) { say(await log()); throw new Error('upload'); }
  const bin = fs.readFileSync(path.join(r.buildPath, 'Sayac_Deneme.ino.bin')), got = await read(); check(got.data.subarray(0, bin.length).equals(bin), `the chip holds the new program: ${bin.length} bytes`);
  await w.locator('nav').getByRole('button', { name: 'Debug', exact: true }).click(); await w.locator('.margin .line-numbers', { hasText: /^15$/ }).click(); await w.getByRole('button', { name: 'Start on the board' }).click();
  const on = await w.locator('.stopline').waitFor({ timeout: 900000 }).then(() => true, () => false); await shot('stm32-debug'); if (!check(on, 'debugger stops at the breakpoint')) { say((await w.locator('.toast.bad').allInnerTexts()).join(' | '), await log()); throw new Error('debug'); }
  const value = async () => call('debug.evaluate', 'counter'), one = await value(); await w.getByRole('button', { name: 'Resume' }).click(); await w.waitForTimeout(2500); const two = await value(); check(Number(two) === Number(one) + 1, `counter ${one}, one round later ${two}`);
  await w.getByRole('button', { name: 'Step into' }).click(); await w.waitForTimeout(2500); say('     step into:', (await w.locator('.hit').allInnerTexts()).slice(0, 3).join(' < ').replace(/\s+/g, ' ')); await shot('stm32-debug-step');
  const stop = async () => { await w.waitForTimeout(400); await w.locator('.stopline').waitFor({ timeout: 20000 }); await w.waitForTimeout(1200); };
  await w.locator('summary', { hasText: 'Peripherals' }).click(); await w.getByPlaceholder(/Find a unit/).fill('GPIOC'); await w.getByRole('button', { name: 'GPIOC', exact: true }).click(); const odr = w.locator('.reg', { hasText: 'ODR' }).locator('code').first(); await odr.waitFor({ timeout: 15000 }); const lamp = async () => { const t = await odr.innerText(); if (!/^0x/.test(t)) throw new Error('no value for ODR: ' + t); return (parseInt(t, 16) >> 13) & 1; }, l1 = await lamp(), c1 = Number(await value());
  await w.getByRole('button', { name: 'Resume' }).click(); await stop(); const l2 = await lamp(), c2 = Number(await value()); check(l1 === c1 % 2 && l2 === c2 % 2 && l1 !== l2, `GPIOC_ODR bit 13 follows the program: ${l1} at ${c1}, ${l2} at ${c2}`); await shot('stm32-registers');
  await call('debug.assign', 'counter', '1000', 0); check(await value() === '1000', 'counter was changed to 1000 on the board');
  const mem = await call('debug.memory', 'counter', 4); check(Buffer.from(Object.values(mem.bytes)).readInt32LE() === 1000, `memory at 0x${mem.address.toString(16)} holds 1000`);
  await w.locator('.bp').first().getByRole('button', { name: 'Remove' }).click(); await w.getByPlaceholder(/Name of a variable/).fill('counter'); await w.keyboard.press('Enter'); await w.waitForTimeout(1000); await w.getByRole('button', { name: 'Resume' }).click(); await stop(); const said = await w.locator('.warnbox.ok').innerText().catch(() => (async () => 'nothing: ' + (await w.locator('.toast.bad').allInnerTexts()).join(' | '))()); check(/1000 → 1001/.test(said), `stops when counter changes: ${said.replace(/\s+/g, ' ')}`); await shot('stm32-changed');
  await w.locator('.dbar').getByRole('button', { name: 'Stop' }).click(); await w.getByRole('button', { name: 'Start on the board' }).waitFor({ timeout: 20000 }); check(true, 'debugger ended');
} catch (e) { failed++; say('STOPPED', e.message.split('\n')[0]); }
finally {
  if (written) {
    await call('debug.stop').catch(() => {}); await app.evaluate(({ dialog }, f) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [f] }); }, path.resolve(backup)); const ok = await call('chip.write', at).then(() => true, (e) => e.message); say('     restore:', ok); if (ok !== true) say(await log());
    const end = await read().catch(() => undefined); check(end?.data.equals(want), `the board holds the backup again, whole flash: ${end && hash(end.data)}`);
  }
}
console.log(failed ? `${failed} FAILED` : 'ALL OK'); await app.close(); process.exit(failed ? 1 : 0);
