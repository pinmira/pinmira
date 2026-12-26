// Opens every page of the app at window sizes from a small laptop to 4K and measures the layout:
// text that is cut off without "...", controls outside the window or on top of each other, sideways
// scrolling, too small text, and the share of the window that is left for the code.
// Usage: PINMIRA_E2E=<folder> node sizes.mjs <screenshot dir>
import { focused, goFirst } from './first.mjs';
import { _electron } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const appDir = path.resolve(import.meta.dirname, '../..'), shots = process.argv[2], root = process.env.PINMIRA_E2E;
if (!root || !shots) { console.error('Set PINMIRA_E2E and give a screenshot folder.'); process.exit(2); }
fs.mkdirSync(shots, { recursive: true });
const SIZES = [[900, 560], [1024, 600], [1093, 574], [1280, 680], [1366, 728], [1440, 860], [1920, 1040], [2560, 1400], [3440, 1400], [3840, 2080]];
const work = path.join(root, 'work', 'e2e3'); fs.rmSync(work, { recursive: true, force: true });
const sketch = path.join(work, 'Olcum'), profile = path.join(work, 'profile'); fs.mkdirSync(sketch, { recursive: true }); fs.mkdirSync(profile, { recursive: true });
fs.writeFileSync(path.join(sketch, 'Olcum.ino'), '#include "cok_uzun_adli_bir_yardimci_dosya.h"\nint sayac = 0;\n\nvoid setup() {\n  Serial.begin(115200);\n}\n\nvoid loop() {\n  Serial.print("sicaklik:"); Serial.print(analogRead(A0)); Serial.print(" nem:"); Serial.println(sayac++ % 100);\n  delay(50);\n}\n');
fs.writeFileSync(path.join(sketch, 'cok_uzun_adli_bir_yardimci_dosya.h'), '#pragma once\nint yok = 1;\n');
const results = [];
/** Everything is measured in the page itself, in real screen pixels where size matters. */
const measure = () => {
  const zoom = window.outerWidth && window.devicePixelRatio, bad = [], W = innerWidth, H = innerHeight;
  const name = (e) => `${e.tagName.toLowerCase()}${e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\s+/).join('.') : ''} "${(e.textContent || e.title || e.getAttribute('aria-label') || '').trim().slice(0, 28)}"`;
  const scrolls = (e) => { for (let p = e.parentElement; p; p = p.parentElement) { const s = getComputedStyle(p); if (/auto|scroll|hidden/.test(s.overflowX + s.overflowY)) return p; } return null; };
  const seen = [...document.querySelectorAll('#root *')].filter((e) => !e.closest('.monaco-editor, .uplot, svg') && e.checkVisibility() && e.getBoundingClientRect().width > 0);
  for (const e of seen) {
    const s = getComputedStyle(e), r = e.getBoundingClientRect(), own = [...e.childNodes].some((n) => n.nodeType === 3 && n.data.trim());
    const p = scrolls(e), pr = p?.getBoundingClientRect(), reach = (() => { for (let q = p; q; q = scrolls(q)) if (/auto|scroll/.test(getComputedStyle(q).overflowY + getComputedStyle(q).overflowX)) return true; return false; })();
    if (!reach && (r.right > W + 1 || r.bottom > H + 1 || r.left < -1 || r.top < -1) && (own || /BUTTON|INPUT|SELECT/.test(e.tagName))) bad.push('outside ' + name(e));
    if (own && !/^(auto|scroll)$/.test(s.overflowX) && s.overflowX !== 'visible' && e.scrollWidth > e.clientWidth + 1 && s.textOverflow !== 'ellipsis') bad.push('cut ' + name(e));
    if (own && pr && !reach && r.width > 1 && (r.right > pr.right + 1.5 || r.bottom > pr.bottom + 1.5) && getComputedStyle(p).textOverflow !== 'ellipsis') bad.push('hidden ' + name(e));
    if (own && s.textOverflow === 'ellipsis' && s.overflowX !== 'visible' && e.scrollWidth > e.clientWidth + 1 && e.clientWidth < 40) bad.push('only-dots ' + name(e));
    // A control that floats over text hides it, even when both are where they belong.
    if (e.tagName === 'BUTTON' && getComputedStyle(e).position === 'absolute') { e.style.visibility = 'hidden'; const under = document.elementFromPoint(r.left + 4, r.top + r.height / 2); e.style.visibility = ''; if (under && [...under.childNodes].some((n) => n.nodeType === 3 && n.data.trim())) bad.push('covers text ' + name(e)); }
    if (e.tagName === 'INPUT' && e.placeholder && !e.value) { const g = document.createElement('canvas').getContext('2d'); g.font = s.font; if (g.measureText(e.placeholder).width > e.clientWidth - parseFloat(s.paddingLeft) - parseFloat(s.paddingRight) + 1) bad.push('cut placeholder ' + e.placeholder); }
    if (/auto|scroll/.test(s.overflowX) && e.scrollWidth > e.clientWidth + 1 && !/tabs|lines|\bpre\b|code2/.test(e.className) && e.tagName !== 'TEXTAREA') bad.push('sideways ' + name(e));
  }
  const controls = seen.filter((e) => /BUTTON|INPUT|SELECT/.test(e.tagName) && !e.closest('.toasts') && (!document.querySelector('.veil') || e.closest('.veil')));
  for (let i = 0; i < controls.length; i++) for (let j = i + 1; j < controls.length; j++) {
    const a = controls[i], b = controls[j]; if (a.contains(b) || b.contains(a)) continue;
    const box = (e) => { const r = e.getBoundingClientRect(), p = scrolls(e)?.getBoundingClientRect(); return p ? { left: Math.max(r.left, p.left), right: Math.min(r.right, p.right), top: Math.max(r.top, p.top), bottom: Math.min(r.bottom, p.bottom) } : r; };
    const x = box(a), y = box(b);
    if (Math.min(x.right, y.right) - Math.max(x.left, y.left) > 2 && Math.min(x.bottom, y.bottom) - Math.max(x.top, y.top) > 2) bad.push(`overlap ${name(a)} / ${name(b)}`);
  }
  const fonts = seen.filter((e) => [...e.childNodes].some((n) => n.nodeType === 3 && n.data.trim())).map((e) => parseFloat(getComputedStyle(e).fontSize)), code = document.querySelector('.code')?.getBoundingClientRect();
  return { zoom, bad: [...new Set(bad)], min: Math.min(...fonts), code: code ? (code.width * code.height) / (W * H) : 0, codeWidth: code?.width ?? 0 };
};
let failed = 0;
const THEMES = { tr: 'dark', en: 'light', es: 'contrast', de: 'contrast-light' };
for (const language of (process.env.LANGS ?? 'tr,en,es,de').split(',')) {
  fs.rmSync(profile, { recursive: true, force: true }); fs.mkdirSync(profile);
  fs.writeFileSync(path.join(profile, 'settings.json'), JSON.stringify({ language, theme: THEMES[language], recent: [sketch], boards: { [sketch]: { fqbn: 'arduino:avr:uno', port: '', programmer: '' } } }));
  const app = await _electron.launch({ args: [appDir], env: { ...process.env, PINMIRA_PROFILE: profile, PINMIRA_DATA: path.join(root, 'data'), PINMIRA_USER: path.join(root, 'user') } });
  const w = await app.firstWindow(); goFirst(app); await focused(w);
  const size = async (a, b, again = 0) => { await app.evaluate(({ BrowserWindow }, [x, y]) => { const z = BrowserWindow.getAllWindows()[0]; if (z.isMinimized()) z.restore(); z.unmaximize(); z.setMinimumSize(1, 1); z.setPosition(0, 0); z.setContentSize(x, y); }, [a, b]); await w.waitForTimeout(350); const now = await app.evaluate(({ BrowserWindow }) => { const z = BrowserWindow.getAllWindows()[0]; return [...z.getContentSize(), z.webContents.getZoomFactor()]; }); if (!now[0] && again < 5) { await w.waitForTimeout(1000); return size(a, b, again + 1); } return now; }; // 0x0: Windows has minimised it (a lock screen, another window).
  const page = async (id, all = SIZES) => {
    for (const [a, b] of all) {
      const [x, y, zoom] = await size(a, b), m = await w.evaluate(measure), text = m.min * zoom;
      if (Math.abs(x - a) > 2 || Math.abs(y - b) > 2) m.bad.unshift(`window is ${x}x${y}`);
      // The code must stay usable, and the smallest text readable.
      if (id.startsWith('panel') && (m.code < 0.17 || m.codeWidth < 330)) m.bad.unshift(`code area ${Math.round(m.code * 100)}% ${Math.round(m.codeWidth)}px`);
      if (text < 8) m.bad.unshift(`text ${text.toFixed(1)}px`);
      results.push({ language, id, size: `${a}x${b}`, zoom, text: +text.toFixed(1), code: Math.round(m.code * 100), bad: m.bad });
      if (m.bad.length) { failed++; console.log('FAIL', language, id, `${a}x${b}`, m.bad.slice(0, 6).join(' ; ')); }
      if ([900, 1093, 1920, 3840].includes(a)) await app.evaluate(async ({ BrowserWindow }) => (await BrowserWindow.getAllWindows()[0].webContents.capturePage()).toPNG().toString('base64')).then((s) => fs.writeFileSync(path.join(shots, `${language}-${id}-${a}.png`), Buffer.from(s, 'base64')));
    }
    console.log('done', language, id);
  };
  await w.locator('footer .dot.ok').first().waitFor({ timeout: 300000 });
  if (!process.env.PY) {
  await page('welcome');
  // The measurement must find faults that are put in on purpose.
  await w.evaluate(() => { const b = document.createElement('div'); b.id = 'fault'; b.innerHTML = '<button style="position:fixed;left:-30px;top:200px">outside</button><button style="position:fixed;left:300px;top:300px;width:90px">one</button><button style="position:fixed;left:350px;top:300px">two</button><div style="position:fixed;left:300px;top:400px;width:40px;overflow:hidden;white-space:nowrap">text that is cut</div><input placeholder="long placeholder" style="position:fixed;left:300px;top:450px;width:40px"><small style="position:fixed;left:300px;top:500px;font-size:6px">tiny</small>'; document.querySelector('#root').append(b); });
  const found = await w.evaluate(measure); await w.evaluate(() => document.getElementById('fault').remove());
  for (const k of ['outside', 'overlap', 'cut div', 'cut placeholder']) if (!found.bad.some((x) => x.startsWith(k))) { failed++; console.log('FAIL self-check', k, found.bad); }
  if (found.min !== 6) { failed++; console.log('FAIL self-check text size', found.min); }
  await size(1440, 860); await w.locator('.recent').first().click(); await w.locator('.tab.on').waitFor(); await w.locator('.dock .chip').waitFor({ timeout: 20000 });
  await w.locator('.step').nth(1).click(); await w.locator('.step.ok, .step.bad').nth(1).waitFor({ timeout: 300000 }); await w.waitForTimeout(500);
  const rail = w.locator('nav button'), n = await rail.count();
  const bottoms = await w.locator('.btabs button').count();
  for (let i = 0; i < n; i++) {
    await size(1440, 860); if (i) await rail.nth(i).click(); else if (!(await w.locator('aside').count())) await rail.nth(0).click();
    await w.waitForTimeout(i === 3 || i === 2 ? 2500 : 400);
    await page('panel-' + (await rail.nth(i).getAttribute('aria-label')).replace(/[^\p{L}]+/gu, '-'));
  }
  // The form for a pin and the battery calculation, opened.
  await size(1440, 860); await rail.nth(await rail.evaluateAll((l) => l.findIndex((x) => /pin/i.test(x.ariaLabel ?? '')))).click(); await w.locator('.pin .add').nth(1).click(); await w.locator('.pinform').waitFor(); await page('pinform');
  await size(1440, 860); await rail.nth(7).click(); await w.locator('.battery').evaluate((e) => { e.closest('details').open = true; e.scrollIntoView(); }); await w.waitForTimeout(300); await page('battery');
  // A lesson with drawing, table and program, and a page of the command reference.
  await size(1440, 860); if (!(await w.locator('.lesson').count())) await rail.nth(4).click(); await w.locator('.lesson').nth(2).click(); await w.locator('.lessonpage h1').waitFor(); for (const d of await w.locator('.deephead').all()) await d.click(); await w.waitForTimeout(600); await page('lesson');
  await size(1440, 860); await w.locator('aside input').first().fill('digitalWrite'); await w.locator('.word').first().click(); await w.locator('.lessonpage h1 code').waitFor(); await w.waitForTimeout(500); await page('reference'); await w.locator('.lessonview .ib').click();
  await size(1440, 860); await w.locator('header .btn').click(); await w.locator('.ln').nth(5).waitFor({ timeout: 300000 });
  for (let i = 0; i < Math.min(4, bottoms); i++) { await size(1440, 860); const b = w.locator('.btabs button').nth(i); const id = (await b.innerText()).replace(/[^\p{L}]+/gu, '-'); await b.click(); await w.waitForTimeout(500); await page('bottom-' + id); }
  await size(1440, 860); await w.locator('header .btn').click(); await w.locator('.step').first().click(); await w.locator('.picker .brow').first().waitFor(); await page('picker'); await w.keyboard.press('Escape');
  // The size keys, and the size that was picked by hand.
  await size(1440, 860); await w.keyboard.press('Control+='); await w.waitForTimeout(300);
  const up = (await size(1440, 860))[2]; await w.keyboard.press('Control+0'); await w.waitForTimeout(300); const auto = (await size(1440, 860))[2];
  if (up !== 1.1 || auto !== 1) { failed++; console.log('FAIL keys', up, auto); } else console.log('OK   keys', up, auto);
  }
  const rail = w.locator('nav button');
  // A MicroPython project: files on the board, the simulated Pico in the lab, and the install window.
  await size(1440, 860); const py = path.join(work, 'Py_' + language), rom = path.join(process.env.PINMIRA_BOOTROM ?? '', 'rp2040-bootrom-b1.bin'); fs.mkdirSync(py, { recursive: true }); fs.mkdirSync(path.join(profile, 'chips'), { recursive: true }); if (fs.existsSync(rom)) fs.copyFileSync(rom, path.join(profile, 'chips', 'rp2040-bootrom-b1.bin'));
  fs.writeFileSync(path.join(py, 'main.py'), 'from machine import Pin\nimport time\n\nled = Pin(15, Pin.OUT)\nwhile True:\n    led.toggle()\n    print("led:", led.value())\n    time.sleep_ms(100)\n');
  await app.evaluate(({ dialog }, p) => { dialog.showOpenDialog = async () => ({ canceled: false, filePaths: [p] }); }, py); await w.locator('.project').click(); await w.locator('.tab.on', { hasText: 'main.py' }).waitFor({ timeout: 15000 }); await w.locator('.pyfiles .group').click(); await w.locator('.btabs button').nth(2).click(); await w.locator('header .btn').click(); await w.locator('.ln', { hasText: 'led' }).nth(4).waitFor({ timeout: 90000 }); await page('python-files');
  await size(1440, 860); await rail.nth(7).click(); await w.locator('aside .leds').waitFor({ timeout: 8000 }); await page('python-lab'); await size(1440, 860); await w.locator('header .btn').click(); await rail.nth(0).click(); if (!(await w.locator('.pyfiles .btn').count())) await w.locator('.pyfiles .group').click(); await w.locator('.pyfiles .btn').nth(1).click(); await w.locator('.pyinstall .brow').nth(3).waitFor(); await w.locator('.pyinstall .brow').first().click(); await page('python-install'); await w.keyboard.press('Escape');
  await app.close();
}
fs.writeFileSync(path.join(shots, 'sonuc.json'), JSON.stringify(results, null, 1));
console.log(`${results.length} layouts, ${failed} with problems`);
process.exit(failed ? 1 : 0);
