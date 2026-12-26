// Opens the user guide in a browser, in both languages and at three widths: every picture is there, every
// tour step points at a place, nothing runs over the edge and nothing is loaded from the internet.
// Usage: node guide.mjs <screenshot dir>
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const page = pathToFileURL(path.resolve(import.meta.dirname, '../../resources/guide/index.html')).href, out = process.argv[2];
if (!out) { console.error('Give a screenshot folder.'); process.exit(2); }
fs.mkdirSync(out, { recursive: true });
const exe = [process.env.CHROME, 'C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'].find((f) => f && fs.existsSync(f));
const b = await chromium.launch({ executablePath: exe });
let failed = 0;
for (const lang of ['tr', 'en']) for (const [width, height] of [[1500, 950], [1093, 574], [420, 860]]) {
  const p = await b.newPage({ viewport: { width, height } }), bad = [];
  p.on('pageerror', (e) => bad.push(e.message));
  p.on('request', (r) => { if (/^https?:/.test(r.url())) bad.push('internet: ' + r.url()); });
  await p.goto(`${page}?lang=${lang}`); await p.waitForTimeout(600);
  const m = await p.evaluate(() => {
    const out = [], tours = [...document.querySelectorAll('.tour')]; let steps = 0;
    for (const t of tours) for (const x of t.querySelectorAll('.steps button').length ? t.querySelectorAll('.steps button') : [null]) { x?.click(); steps++; if (t.querySelector('.hl').style.display === 'none') out.push(`no place: ${t.dataset.tour} ${t.querySelector('h4').textContent}`); }
    if (document.documentElement.scrollWidth > innerWidth + 1) out.push('page is too wide');
    for (const i of document.querySelectorAll('.shot img')) if (!i.naturalWidth) out.push('no picture: ' + i.src);
    for (const a of document.querySelectorAll('nav a')) if (!document.querySelector(a.hash)) out.push('dead link ' + a.hash);
    if (/undefined|\[object|NaN/.test(document.body.innerText)) out.push('broken text');
    for (const t of document.querySelectorAll('svg text')) { const r = t.getBoundingClientRect(), s = t.ownerSVGElement.getBoundingClientRect(); if (r.left < s.left - 1 || r.right > s.right + 1) out.push('text outside the drawing: ' + t.textContent); }
    return { out, steps, tours: tours.length, sections: document.querySelectorAll('section').length };
  });
  bad.push(...m.out); if (bad.length) failed++;
  console.log(bad.length ? 'FAIL' : 'OK  ', lang, width, `${m.sections} chapters, ${m.tours} tours, ${m.steps} steps`, bad.slice(0, 6).join(' ; '));
  if (width !== 1093) await p.screenshot({ path: path.join(out, `${lang}-${width}.png`), fullPage: true });
  await p.close();
}
await b.close(); process.exit(failed ? 1 : 0);
