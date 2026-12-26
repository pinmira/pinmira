import fs from 'node:fs';
import path from 'node:path';
import { expect, it } from 'vitest';
import { parseLesson, TRACKS, type Block } from '../src/shared/lessons';

const dir = path.resolve(import.meta.dirname, '../resources/lessons'), ids = fs.readdirSync(dir).filter((f) => f.endsWith('.les')).map((f) => f.slice(0, -4)).sort(), colours = /^(none|currentColor|transparent|var\(--(ink|dim|line|accent|good|bad|live|side|on|bg|warn|accent-ink|board)\))$/;
it.each(ids)('%s is complete in both languages', (id) => {
  const [tr, en] = (['tr', 'en'] as const).map((l) => parseLesson(id, fs.readFileSync(path.join(dir, id + '.les'), 'utf8'), l));
  const shape = (x: Block[]): unknown[] => x.map((b) => (b.type === 'deep' ? shape(b.blocks) : b.type)); expect(shape(tr.blocks)).toEqual(shape(en.blocks));
  const line = /^words:(.*)$/m.exec(fs.readFileSync(path.join(dir, id + '.les'), 'utf8'))?.[1] ?? '', entries = line.replace(/«[^»]*»/g, 'x').split(';').filter((x) => x.trim()).length; for (const l of [tr, en]) { expect(l.words.length, 'words').toBe(entries); for (const [w, d] of l.words) { expect(w && d, w).toBeTruthy(); expect(d.length, w).toBeGreaterThan(5); } }
  for (const l of [tr, en]) {
    expect(TRACKS).toContain(l.track); expect(TRACKS.indexOf(l.track as never) + 1, 'number and track').toBe(Number(id.slice(0, 2))); expect(l.title && l.goal && l.minutes).toBeTruthy();
    const flat = (x: Block[]): Block[] => x.flatMap((b) => (b.type === 'deep' ? [b, ...flat(b.blocks)] : [b])), blocks = flat(l.blocks), all = (t: string) => blocks.filter((b) => b.type === t); expect(l.blocks.filter((b) => b.type === 'deep').length, 'in depth').toBeGreaterThan(0); expect(all('sources').length, 'sources').toBe(1); expect(all('svg').length, 'drawing').toBeGreaterThan(0); expect(all('task').length, 'task').toBeGreaterThan(0); expect(all('quiz').length, 'questions').toBeGreaterThan(1);
    for (const b of blocks) {
      if (b.type === 'quiz') { expect(b.options.filter((o) => o.right).length, b.question).toBe(1); expect(b.options.length).toBeGreaterThan(1); expect(b.options.every((o) => o.why), b.question).toBe(true); }
      if (b.type === 'svg') { expect(b.text).toMatch(/^<svg [^>]*viewBox="/); expect(b.text).not.toMatch(/<script|<foreignObject|\son\w+=|href=|url\(|<style/i); for (const m of b.text.matchAll(/(?:fill|stroke)="([^"]+)"/g)) expect(m[1], id).toMatch(colours); }
      if (b.type === 'run' && b.python) { expect(b.code.trim(), 'code').toBeTruthy(); expect(b.code.replace(/#.*$/gm, ''), 'letters in code').not.toMatch(/[^\x00-\x7e]/); for (const i of b.inputs) expect(i).toMatch(/^(GP([0-9]|1[0-9]|2[0-25-8])|A[0-2])$/); }
      else if (b.type === 'run') { expect(b.code, 'code').toMatch(/void setup\(\)[\s\S]*void loop\(\)/); expect(b.code.replace(/\/\/.*$/gm, ''), 'letters in code').not.toMatch(/[^\x00-\x7e]/); for (const i of b.inputs) expect(i).toMatch(/^(D([2-9]|1[0-3])|A[0-5])$/); }
      if (b.type === 'table') for (const r of b.rows) expect(r.length, JSON.stringify(r)).toBe(b.rows[0].length);
      for (const m of JSON.stringify(b).matchAll(/\(lesson:([\w-]+)\)/g)) expect(ids, `link to ${m[1]}`).toContain(m[1]);
    }
  }
});
