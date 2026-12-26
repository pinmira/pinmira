import fs from 'node:fs';
import path from 'node:path';
import { afterEach, expect, it } from 'vitest';
import { fill, parseLanguage, say, useLanguage } from '../src/shared/lang';
// @ts-expect-error A plain script.
import { check, sources } from '../scripts/languages.mjs';
afterEach(() => useLanguage('en'));
const dir = path.resolve(import.meta.dirname, '../resources/languages'), ids = fs.readdirSync(dir).filter((f) => /^[a-z]{2,3}(-\w+)?\.json$/.test(f)).map((f) => f.slice(0, -5));
it('finds the texts of the app', () => { const all = [...sources().keys()]; expect(all.length).toBeGreaterThan(900); expect(all).toContain('Build and start'); expect(all).toContain('Sensors'); expect(all.filter((x) => /[çğışÇĞİŞ]/.test(x))).toEqual([]); });
it.each(ids)('%s has every text, and none that is out of date or broken', (id) => { const r = check(id); expect(r.missing).toEqual([]); expect(r.old).toEqual([]); expect(r.broken).toEqual([]); });
it('shows the language, and English where it has no text', () => {
  const x = parseLanguage('xx', '{"name":"X","texts":{"Hello {0}":"Hola {0}","A {0}":"kaputt","<b>B</b>":"<b>C</b>","<b>D</b>":"<i>D</i>","E":5}}'); expect(x.texts).toEqual({ 'Hello {0}': 'Hola {0}', '<b>B</b>': '<b>C</b>' });
  useLanguage('xx', x.texts); expect(say('Selam {0}', 'Hello {0}', 'Ada')).toBe('Hola Ada'); expect(say('a', 'only English')).toBe('only English'); useLanguage('tr'); expect(say('Selam {0}', 'Hello {0}', 'Ada')).toBe('Selam Ada'); expect(fill('{0} {5}', ['a'])).toBe('a {5}');
  for (const bad of ['{}', '{"name":"X"}', 'x', '{"name":3,"texts":{}}']) expect(() => parseLanguage('xx', bad)).toThrow();
});
