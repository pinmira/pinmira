// Collects every English text of the app and compares the language files with it.
// node scripts/languages.mjs            what is missing or out of date in each language
// node scripts/languages.mjs --write xx a list of the missing texts of language xx, to be filled in (xx.todo.json)
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
const app = path.resolve(import.meta.dirname, '..'), plain = (s) => s.replace(/\\n/g, '\n').replace(/\\u([0-9a-f]{4})/gi, (_m, h) => String.fromCharCode(parseInt(h, 16))).replace(/\\(.)/g, '$1'), read = (f) => fs.readFileSync(path.join(app, f), 'utf8');
const Q = `(?:'((?:[^'\\\\]|\\\\.)*)'|"((?:[^"\\\\]|\\\\.)*)"|\`((?:[^\`\\\\$]|\\\\.)*)\`)`, one = (m, k) => plain(m[k] ?? m[k + 1] ?? m[k + 2] ?? '');
/** English texts and the file they are in. The same word in both languages, such as Port, may be translated but need not be. */
export function sources() {
  const out = new Map(), extra = new Set(), add = (tr, en, file) => { if (!/\p{L}{2}/u.test(en.replace(/<[^>]*>|\{\w+\}/g, ''))) return; if (tr === en) extra.add(en); else out.set(en, file); };
  const take = (file, before, after = '') => { for (const m of read(file).matchAll(new RegExp(`${before}${Q}, ${Q}${after}`, 'g'))) add(one(m, 1), one(m, 4), file); };
  take('src/renderer/src/i18n.ts', '\\[', '\\]'); take('src/renderer/src/i18n.ts', '/i?, ', '\\]'); take('src/shared/python.ts', '/, ', '\\]');
  for (const f of ['src/shared/explain.ts', 'src/main/index.ts']) take(f, 'say\\(');
  // The guide is built once, and every text it asks for is noted; the rest are texts that appear on a click.
  const guide = 'resources/guide/guide.js', ask = new Proxy({}, { get: (_o, k) => { if (typeof k === 'string') add('', k, guide); } }), box = vm.createContext({ window: { LANGUAGE: { id: 'xx', texts: ask }, addEventListener() {} }, document: {}, console });
  vm.runInContext(read(guide) + "\nlang = 'xx'; PARTS();", box); take(guide, 'T\\(', '\\)');
  for (const w of ['Port', 'Baud', 'Flash', 'Hex', 'Git']) if (out.has(w)) { out.delete(w); extra.add(w); }
  for (const m of (/const TOPICS[^=]*= \{([^}]*)\}/.exec(read('src/renderer/src/Panels.tsx'))?.[1] ?? '').matchAll(/(?:'([^']+)'|(\w+)): '/g)) out.set(m[1] ?? m[2], 'src/renderer/src/Panels.tsx');
  sources.extra = extra; return out;
}
const marks = (s) => (s.match(/\{\w+\}|<\/?[a-z][^>]*>/g) ?? []).sort().join(' ');
export function check(id) {
  const all = sources(), have = JSON.parse(fs.readFileSync(path.join(app, 'resources/languages', id + '.json'), 'utf8')).texts;
  return { all: all.size, missing: [...all.keys()].filter((k) => !have[k]), old: Object.keys(have).filter((k) => !all.has(k) && !sources.extra.has(k)), broken: Object.entries(have).filter(([k, v]) => marks(k) !== marks(v)).map(([k]) => k) };
}
if (process.argv[1] && path.resolve(process.argv[1]) === path.resolve(import.meta.filename)) {
  const w = process.argv.indexOf('--write'), dir = path.join(app, 'resources/languages');
  if (w > 0) { const id = process.argv[w + 1], f = path.join(dir, id + '.json'), have = fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')).texts : {}, todo = [...sources().keys()].filter((k) => !have[k]); const to = process.argv[w + 2] ?? path.join(dir, id + '.todo.json'); fs.writeFileSync(to, JSON.stringify(Object.fromEntries(todo.map((k) => [k, ''])), null, 1) + '\n'); console.log(todo.length, 'texts to translate in', to); }
  else for (const f of fs.readdirSync(dir).filter((x) => /^[a-z]{2,3}(-\w+)?\.json$/.test(x))) { const r = check(f.slice(0, -5)); console.log(f, `${r.all - r.missing.length}/${r.all} translated, ${r.old.length} out of date, ${r.broken.length} broken`); for (const k of ['missing', 'old', 'broken']) for (const x of r[k].slice(0, 5)) console.log('   ', k + ':', x.slice(0, 100)); }
}
