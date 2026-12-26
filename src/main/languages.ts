// Language files that come with the app, and those the user has put into the folder "languages" next to the settings.
import { app } from 'electron';
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { parseLanguage, useLanguage, type LanguageItem, type Texts } from '../shared/lang';

const shipped = () => (app.isPackaged ? process.resourcesPath : path.join(app.getAppPath(), 'resources'));
export const ownFolder = () => path.join(app.getPath('userData'), 'languages');
let known: Map<string, LanguageItem & { texts: Texts }> | undefined;
function load() {
  known = new Map();
  for (const d of [path.join(shipped(), 'languages'), ownFolder()]) { let l: string[] = []; try { l = fs.readdirSync(d); } catch { continue; } for (const f of l.sort()) { const id = /^([a-z]{2,3}(?:-[A-Za-z]{2,4})?)\.json$/.exec(f)?.[1]; if (!id || id === 'tr' || id === 'en') continue; try { known.set(id, parseLanguage(id, fs.readFileSync(path.join(d, f), 'utf8').replace(/^\ufeff/, ''))); } catch { /* A broken file is as good as none. */ } } }
  return known;
}
export function languages(again = false): LanguageItem[] { const m = again || !known ? load() : known; return [{ id: 'en', name: 'English' }, { id: 'tr', name: 'Türkçe' }, ...[...m.values()].map(({ id, name, draft }) => ({ id, name, draft })).sort((a, b) => a.name.localeCompare(b.name))]; }
export const textsOf = (id: string): Texts => (known ?? load()).get(id)?.texts ?? {};
export const setLanguage = (id: string) => useLanguage(id, textsOf(id));
/** The guide is one page that builds itself. For a language file it gets the texts along. The name becomes part of a path, so only known ones count. */
export function guidePage(wanted: string): string {
  const id = languages().some((x) => x.id === wanted) ? wanted : 'en';
  const dir = path.join(shipped(), 'guide'); if (id === 'tr' || id === 'en') return path.join(dir, `${id}.html`);
  const to = path.join(app.getPath('userData'), 'guide'), html = fs.readFileSync(path.join(dir, 'en.html'), 'utf8'), data = JSON.stringify({ id, name: languages().find((x) => x.id === id)?.name ?? id, texts: textsOf(id) }).replace(/</g, '\\u003c');
  fs.mkdirSync(to, { recursive: true }); const f = path.join(to, `${id}.html`);
  fs.writeFileSync(f, html.replace(/<html[^>]*>/, `<html lang="${id}" data-lang="${id}">`).replace('<head>', `<head>\n<base href="${pathToFileURL(dir).href}/">\n<script>window.LANGUAGE = ${data};</script>`)); return f;
}
