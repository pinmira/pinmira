// The command reference, loaded once per language, and the look-up from the code.
import * as monaco from 'monaco-editor';
import { keyOf, lookUp, lookUpPython, type Entry } from '../../shared/reference';
import { t } from './i18n';
import { keysOf } from './keys';
import { call, useStore } from './store';

let list: Promise<Entry[]> | undefined, language = '';
export function reference(): Promise<Entry[]> { const l = useStore.getState().settings?.language ?? ''; if (!list || l !== language) { language = l; list = call('learn.reference').catch(() => []); } return list; }
const py = (m: monaco.editor.ITextModel) => m.getLanguageId() === 'python';
const at = async (m: monaco.editor.ITextModel, p: monaco.IPosition) => { const w = m.getWordAtPosition(p), line = m.getLineContent(p.lineNumber); return w && !(py(m) ? /#/ : /\/\//).test(line.slice(0, w.startColumn)) ? (py(m) ? lookUpPython : lookUp)(await reference(), w.word, line.slice(0, w.startColumn - 1), m.getValue()) : undefined; };
const PLAIN = /^(if|else|for|while|do|switch|case|return|break|continue|goto|int|char|void|bool|boolean|byte|word|long|short|float|double|unsigned|const|static|struct|class|enum|auto|true|false|setup|loop)$/;
export function registerReference(lang: string) {
  monaco.languages.registerHoverProvider(lang, { async provideHover(m, p) {
    const e = await at(m, p); if (!e || PLAIN.test(e.name)) return null; // Words of every second line would be in the way.
    return { contents: [{ value: [`**${e.name}**: ${e.about}`, ...e.use.map((u) => '`' + u + '`'), ...e.traps.slice(0, 1).map((x) => `⚠ ${x}`), `${keysOf('explain')}: ${t('refMore')}`].join('\n\n') }] };
  } });
}
/** Opens the page of the command under the cursor. */
export async function explain() {
  const e = monaco.editor.getEditors().find((x) => x.hasTextFocus()), p = e?.getPosition(), m = e?.getModel(), found = m && p ? await at(m, p) : undefined;
  useStore.setState(found ? { lesson: 'ref:' + keyOf(found), diff: undefined } : { panel: 'learn' });
}
