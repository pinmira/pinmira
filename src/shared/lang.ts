// Texts in the language of the user. Turkish and English live in the code, side by side. Every other language is one file
// in resources/languages (or in the user's own folder) that maps the English text to its translation. What is missing there is shown in English.
export interface LanguageItem { id: string; name: string; /** Not checked by a native speaker yet. */ draft?: boolean; /** Share of the texts that are translated, 0 to 1. */ share?: number }
export type Texts = Record<string, string>;
let lang = 'en', texts: Texts = {};
export function useLanguage(id: string, t: Texts = {}) { lang = id; texts = t; }
export const language = () => lang;
/** Lessons, examples and the command reference exist in Turkish and English. */
export const contentOf = (id: string): 'tr' | 'en' => (id === 'tr' ? 'tr' : 'en');
/** Puts values into {0}, {1}… */
export const fill = (s: string, a: (string | number)[]) => (a.length ? s.replace(/\{(\d)\}/g, (m, i) => String(a[Number(i)] ?? m)) : s);
export const say = (tr: string, en: string, ...a: (string | number)[]) => fill(lang === 'tr' ? tr : texts[en] ?? en, a);
const marks = (s: string) => (s.match(/\{\w+\}|<\/?[a-z][^>]*>/g) ?? []).sort().join();
/** Reads a language file. Entries that lost a placeholder or a tag are left out, so a bad file cannot break a sentence. */
export function parseLanguage(id: string, json: string): LanguageItem & { texts: Texts } {
  const d = JSON.parse(json) as { name?: unknown; draft?: unknown; texts?: unknown }, out: Texts = {};
  if (typeof d.name !== 'string' || !d.name || typeof d.texts !== 'object' || !d.texts) throw new Error('LANGUAGE_FILE ' + id);
  for (const [en, x] of Object.entries(d.texts)) if (typeof x === 'string' && x && marks(x) === marks(en)) out[en] = x;
  return { id, name: d.name.slice(0, 40), draft: !!d.draft, texts: out };
}
