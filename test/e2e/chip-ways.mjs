// Asks the app to read one board of every installed package, and the boards that are connected. Reads only, writes to no board.
// Usage: PINMIRA_E2E=<folder> node chip-ways.mjs <screenshot dir> [NANO=COM5] [STM=COM6]
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), [shots, ...rest] = process.argv.slice(2), root = process.env.PINMIRA_E2E, work = path.join(root, 'work', 'yollar'), profile = path.join(work, 'profile'), arg = (n) => rest.find((x) => x.startsWith(n + '='))?.slice(n.length + 1);
fs.mkdirSync(shots, { recursive: true }); fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(profile, { recursive: true });
const make = (n) => { const d = path.join(work, n); fs.mkdirSync(d); fs.writeFileSync(path.join(d, n + '.ino'), 'void setup() {}\nvoid loop() {}\n'); return d; }, N = make('Nano'), S = make('Mavi');
fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language: 'tr', recent: [S, N], boards: { [N]: { fqbn: 'arduino:avr:nano:cpu=atmega328old', port: arg('NANO') ?? '', programmer: '' }, [S]: { fqbn: 'STMicroelectronics:stm32:GenF1:pnum=BLUEPILL_F103C8', port: arg('STM') ?? '', programmer: '' } } }));
const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } }), w = await app.firstWindow(); let failed = 0;
await w.getByText('Motor hazır').waitFor({ timeout: 300000 });
const open = async (i) => { await w.locator('.recent').nth(i).click(); await w.locator('.tab.on').waitFor(); await w.waitForTimeout(3000); await w.locator('nav').getByRole('button', { name: 'Kartlar', exact: true }).click(); const d = w.locator('details.sec', { hasText: 'Kartın içindeki program' }).first(); await d.locator('summary').first().click(); await d.scrollIntoViewIfNeeded(); return d; };
const shot = (n) => w.screenshot({ path: path.join(shots, n + '.png') }), check = (ok, text) => { if (!ok) failed++; console.log(ok ? 'OK  ' : 'FAIL', text); };

const stm = await open(0); check((await stm.locator('.readway').innerText()).includes('Üç yol var'), 'STM32 names its three ways'); await stm.locator('.readway summary').click(); await stm.locator('svg').scrollIntoViewIfNeeded(); await w.waitForTimeout(400); await shot('stm-baglanti');
{ const t = Date.now(); await stm.getByRole('button', { name: 'Kartı oku' }).click(); const e = w.getByText(/STM32’ye ulaşılamadı|program okundu/).first(); await e.waitFor({ timeout: 60000 }); check(true, `Blue Pill on ${arg('STM') ?? 'no port'}: ${(await e.innerText()).slice(0, 90)} (${Date.now() - t} ms)`); await shot('stm-okuma'); }

const boards = await w.evaluate(async () => { const l = await window.ide.call('boards.all'), seen = new Map(); for (const b of l) { const k = b.fqbn.split(':').slice(0, 2).join(':'); if (!seen.has(k)) seen.set(k, b.fqbn); } return [...seen.values()]; });
for (const fqbn of boards) { const t = Date.now(), r = await w.evaluate(async ([fqbn, sketch]) => { try { return { ok: await window.ide.call('chip.read', { fqbn, port: '', sketch, programmer: '' }) }; } catch (e) { return { error: String(e.message ?? e) }; } }, [fqbn, S]); const code = /([A-Z0-9]+_[A-Z_]+)/.exec(r.error ?? '')?.[1]; check(!!code || /BOOTSEL|picotool|no accessible/i.test(r.error ?? ''), `${fqbn.padEnd(52)} ${code ?? (r.error ?? 'read?').replace(/\s+/g, ' ').slice(0, 120)}  ${Date.now() - t} ms`); }

if (arg('NANO')) { await w.reload(); await w.locator('.recent').first().waitFor({ timeout: 60000 }); const names = await w.locator('.recent').allInnerTexts(), d = await open(names.findIndex((x) => x.includes('Nano'))), t = Date.now(); await d.getByRole('button', { name: 'Kartı oku' }).click(); await d.getByText('program okundu').waitFor({ timeout: 90000 }); check(true, `Nano: ${(await d.locator('.chipbox b').first().innerText())} (${Date.now() - t} ms)`); await shot('nano-okuma'); }
console.log(failed ? `${failed} FAILED` : 'ALL OK'); await app.close(); process.exit(failed ? 1 : 0);
