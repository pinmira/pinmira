// Looks at the content of all lessons: drawings (text outside, on top of other text or crossed by a line), links to sources,
// sentence length of the first floor, and how much there is. Usage: node lesson-audit.mjs <report file> [--links] [--shots dir]
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const dir = path.resolve(import.meta.dirname, '../../resources/lessons'), [report, ...o] = process.argv.slice(2), shots = o.includes('--shots') && o[o.indexOf('--shots') + 1], out = [], say = (s) => out.push(s);
const pick = (s, l) => s.replace(/«([^¦»]*)¦([^»]*)»/g, (_m, a, b) => (l === 'tr' ? a : b)), files = fs.readdirSync(dir).filter((f) => f.endsWith('.les')).sort();
const b = await chromium.launch({ channel: 'msedge', headless: true }), w = await b.newPage({ viewport: { width: 860, height: 700 } }); if (shots) fs.mkdirSync(shots, { recursive: true });
const css = { dark: '--ink:#ece8ee;--dim:#a49dae;--line:#35313d;--accent:#d9824a;--good:#7ccf8a;--bad:#ff7f7a;--live:#ffd166;--side:#1f1d24;--on:#3b2e29;--bg:#17161b;--warn:#f2c25b;--board:#26202a;--accent-ink:#1b120b', light: '--ink:#2a2320;--dim:#6b5f58;--line:#d8cfc7;--accent:#a9551f;--good:#227038;--bad:#b92a26;--live:#e08a00;--side:#f6f2ee;--on:#f3dccb;--bg:#fffdfb;--warn:#865300;--board:#efe4da;--accent-ink:#fff' };
let svgs = 0, faults = 0; const sum = { words: 0, deep: 0, svg: 0, run: 0, quiz: 0, math: 0, sources: 0, tasks: 0 }, links = new Map(), rows = [];
for (const f of files) {
  const raw = fs.readFileSync(path.join(dir, f), 'utf8').replace(/\r\n/g, '\n'), id = f.slice(0, 5), row = { id };
  for (const lang of ['tr', 'en']) {
    const s = pick(raw, lang), body = s.slice(s.indexOf('\n---\n') + 5), pics = [...body.matchAll(/:::svg\n([\s\S]*?)\n:::/g)].map((m) => m[1]);
    for (const [i, svg] of pics.entries()) {
      svgs++; await w.setContent(`<body style="margin:0;background:var(--bg);${css.dark}"><div style="width:820px;font:15px 'Segoe UI';color:var(--ink)">${svg}</div>`);
      const bad = await w.evaluate(() => {
        const e = document.querySelector('svg'), v = e.viewBox.baseVal, m = e.getScreenCTM(), out = [], texts = [...e.querySelectorAll('text')].filter((t) => t.textContent.trim()).map((t) => { const r = t.getBoundingClientRect(), k = m.a; return { t: t.textContent.trim().slice(0, 28), x: (r.left - m.e) / k, y: (r.top - m.f) / k, w: r.width / k, h: r.height / k, size: parseFloat(getComputedStyle(t).fontSize), turned: /rotate/.test(t.getAttribute('transform') ?? '') }; });
        for (const t of texts) { if (t.x < v.x - 1 || t.y < v.y - 3 || t.x + t.w > v.x + v.width + 1 || t.y + t.h > v.y + v.height + 4) out.push(`outside "${t.t}"`); if (t.size * m.a < 10.5) out.push(`small ${(t.size * m.a).toFixed(1)}px "${t.t}"`); }
        for (let i = 0; i < texts.length; i++) for (let j = i + 1; j < texts.length; j++) { const a = texts[i], b = texts[j], x = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), y = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y); if (x > 2 && y > Math.min(a.h, b.h) * 0.35) out.push(`overlap "${a.t}" / "${b.t}"`); }
        return out;
      });
      for (const x of bad) { faults++; say(`${id} ${lang} drawing ${i + 1}: ${x}`); }
      if (shots && lang === 'tr') { const box = await w.locator('svg').boundingBox(); if (box) { await w.screenshot({ path: path.join(shots, `${id}-${i + 1}.png`), clip: { x: 0, y: 0, width: 820, height: Math.min(700, Math.ceil(box.height)) } }); } }
    }
    if (lang === 'tr') {
      const deep = [...body.matchAll(/:::deep[^\n]*\n([\s\S]*?)\n:::end/g)].map((m) => m[1]).join('\n'), plain = (t) => t.replace(/:::(svg|run[^\n]*|py[^\n]*|sources|math)\n[\s\S]*?\n:::/g, '').replace(/```\n[\s\S]*?\n```/g, '').replace(/:::\w*|[*`#|>-]|=>/g, ' '), first = body.replace(/:::deep[^\n]*\n[\s\S]*?\n:::end/g, ''), words = (t) => (plain(t).match(/[\p{L}\d]+/gu) ?? []).length, n = (r) => (body.match(r) ?? []).length;
      Object.assign(row, { words: words(first), deep: words(deep), svg: pics.length, run: n(/^:::(run|py)\b/gm), quiz: n(/^:::quiz/gm), math: n(/^:::math/gm), tasks: n(/^:::task/gm), sources: ([...body.matchAll(/:::sources\n([\s\S]*?)\n:::/g)][0]?.[1].match(/^- /gm) ?? []).length }); for (const k in sum) sum[k] += row[k];
      const text = plain(first).split('\n').filter((l) => l.trim()).join('\n'), long = text.split(/(?<=[.!?])\s|\n/).map((x) => x.trim()).filter((x) => (x.match(/[\p{L}\d]+/gu) ?? []).length > 26); for (const l of long) say(`${id} long sentence: ${l.slice(0, 110)}`);
    }
  }
  for (const m of pick(raw, 'en').matchAll(/^- .*<(https:\/\/[^>]+)>$/gm)) links.set(m[1], [...(links.get(m[1]) ?? []), id]);
  rows.push(row);
}
await b.close();
if (o.includes('--links')) { const list = [...links.keys()]; let k = 0; await Promise.all(Array.from({ length: 10 }, async () => { while (k < list.length) { const u = list[k++]; let r = ''; for (const method of ['HEAD', 'GET']) { try { const x = await fetch(u, { method, headers: { 'user-agent': 'Mozilla/5.0', range: 'bytes=0-200' }, redirect: 'follow', signal: AbortSignal.timeout(30000) }); r = String(x.status); await x.body?.cancel(); if (x.ok) { r = ''; break; } } catch (e) { r = e.cause?.code ?? e.name; } } if (r) say(`link ${r} ${u} (${links.get(u).join(', ')})`); } })); }
const head = [`${files.length} lessons, ${svgs / 2} drawings, ${faults} drawing faults, ${links.size} different sources`, `words first floor ${sum.words}, in depth ${sum.deep}, programs ${sum.run}, questions ${sum.quiz}, tasks ${sum.tasks}, formula boxes ${sum.math}`, ''];
fs.writeFileSync(report, [...head, ...out, '', 'lesson\twords\tdeep\tdrawings\tprograms\tquestions\tsources', ...rows.map((r) => [r.id, r.words, r.deep, r.svg, r.run, r.quiz, r.sources].join('\t'))].join('\n') + '\n'); console.log(head.join('\n'), out.length, 'notes');
