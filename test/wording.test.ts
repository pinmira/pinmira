// Every text starts with a capital letter, except those that always follow a number or stand in the middle of a line.
import fs from 'node:fs';
import path from 'node:path';
import { expect, it } from 'vitest';
const INSIDE = new Set('results change dropped lines starting ready stopped failed errors conflictCount pinConflict notFound replaceAsk replacedFiles replacedPlaces libOld newest chipProgram chipFiles refMore min2 hours2 days2 years2 lintIsrDelay'.split(' '));
it('labels start with a capital letter', () => {
  const s = fs.readFileSync(path.resolve(import.meta.dirname, '../src/renderer/src/i18n.ts'), 'utf8'), wrong = [...s.matchAll(/(\w+): \['((?:[^'\\]|\\.)*)', '((?:[^'\\]|\\.)*)'\]/g)].filter((m) => !INSIDE.has(m[1]) && [m[2], m[3]].some((x) => /^\p{Ll}/u.test(x))).map((m) => m[1]);
  expect(wrong).toEqual([]);
});
