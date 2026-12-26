// MicroPython projects in the window: checking while typing, running, writing to the board, simulating.
import * as monaco from 'monaco-editor';
import type { CodeNote } from '../../shared/api';
import { mainOf, type PyProblem } from '../../shared/python';
import { dedent } from '../../shared/pincode';
import { t } from './i18n';
import { useIntel } from './intel';
import { reference, registerReference } from './reference';
import { call, guard, openFile, saveAll, samePath, selectPort, setPython, toast, useStore } from './store';

const S = useStore.getState, low = (p: string) => p.replace(/\\/g, '/').toLowerCase(), PY = /\.py$/i;
const say = (text: string, error = false) => useStore.setState((s) => ({ output: [...s.output, { text, error }].slice(-5000) }));
/** Path of a file as it is on the board. */
const rel = (path: string) => path.slice((S().sketch ?? '').length + 1).replace(/\\/g, '/');
const local = (file: string) => { const d = S().sketch ?? ''; return d + (d.includes('\\') ? '\\' : '/') + (d.includes('\\') ? file.replace(/^\//, '').replace(/\//g, '\\') : file.replace(/^\//, '')); };
const names = () => S().tree.filter((n) => !n.dir).map((n) => n.name);
export const mainFile = () => { const n = mainOf(names()); return n && S().tree.find((x) => x.name === n)?.path; };

const note = (path: string, p: PyProblem): CodeNote => ({ severity: 'ERROR', message: p.message, file: path, line: Math.max(1, p.line), column: 1, endLine: Math.max(1, p.line), endColumn: 1000, source: 'MicroPython', code: '', raw: p.message });
const put = (path: string, list: CodeNote[]) => useIntel.setState((s) => ({ status: 'ready', notes: { ...s.notes, [low(path)]: list } }));

/** Looks at one file; only what the compiler finds, so half a program is no problem. */
async function check(path: string, text: string): Promise<boolean> {
  const p = await call('py.check', rel(path), text).catch(() => null);
  if (S().python) put(path, p ? [note(path, p)] : []);
  return !p;
}
const waiting = new Map<string, ReturnType<typeof setTimeout>>();
useStore.subscribe((s, o) => {
  if (!s.python || s.settings?.codeCheck === false) return;
  for (const x of s.tabs) if (PY.test(x.name) && o.tabs.find((y) => y.path === x.path)?.text !== x.text) { clearTimeout(waiting.get(x.path)); waiting.set(x.path, setTimeout(() => void check(x.path, x.text), 400)); }
});

/** Checks every Python file of the project before anything goes to a board. */
async function good(): Promise<boolean> {
  const list: string[] = [], walk = (n: typeof S extends () => infer T ? T extends { tree: infer U } ? U : never : never) => { for (const x of n) if (x.dir) walk(x.children ?? []); else if (PY.test(x.name)) list.push(x.path); }; walk(S().tree);
  let bad: string | undefined; for (const f of list) if (!(await check(f, S().tabs.find((x) => samePath(x.path, f))?.text ?? await call('fs.read', f).catch(() => '')))) bad ??= f;
  if (bad) { useStore.setState({ bottom: 'problems' }); toast(t('pyFix'), true); }
  return !bad;
}
const ready = async () => { if (!S().sketch || S().busy || !(await saveAll())) return false; useStore.setState({ diagnostics: [] }); if (!S().port) { toast(t('needPort'), true); useStore.setState({ picker: true }); return false; } return good(); };

/** Runs the open file on the board; nothing is stored there. */
async function runOnBoard() {
  if (S().pyRunning) { await guard(() => call('py.stop')); return; }
  if (!(await ready())) return;
  const tab = S().tabs.find((x) => x.path === S().active && PY.test(x.name)), path = tab?.path ?? mainFile(); if (!path) return;
  const text = tab?.text ?? await call('fs.read', path);
  useStore.setState({ busy: 'upload', bottom: S().bottom === 'plotter' ? 'plotter' : 'monitor' });
  await guard(() => call('py.run', S().port, rel(path), text)); useStore.setState({ busy: '' });
}
/** Runs a few lines after the program that ran before; its variables are still there. */
export async function runSelection(text: string) {
  if (!S().python || S().busy) return; if (!text.trim()) { toast(t('needSelection'), true); return; }
  if (S().pyRunning) await guard(() => call('py.stop')); if (!S().port) { toast(t('needPort'), true); useStore.setState({ picker: true }); return; }
  useStore.setState({ busy: 'upload', diagnostics: [], bottom: S().bottom === 'plotter' ? 'plotter' : 'monitor' });
  await guard(() => call('py.run', S().port, '', dedent(text), true)); useStore.setState({ busy: '' });
}
/** Writes the project to the board; main.py starts there and from then on with every power-up. */
async function writeToBoard() {
  if (!(await ready())) return;
  const dir = S().sketch!, start = Date.now();
  if (!names().includes('main.py')) toast(t('pyNoMain'), true);
  useStore.setState({ busy: 'upload', bottom: S().bottom === 'plotter' ? 'plotter' : 'monitor' });
  const r = await guard(() => call('py.upload', S().port, dir)); useStore.setState({ busy: '' });
  if (!r) return;
  say(`${t('pyWritten')}: ${r.sent.length ? r.sent.join(', ') : '–'}${r.same ? ` · ${t('pySame')}: ${r.same}` : ''} · ${((Date.now() - start) / 1000).toFixed(1)} s\n`); toast(r.sent.length ? `${t('pyWritten')}: ${r.sent.length}` : t('pyAllSame'));
  useStore.setState((s) => ({ pyStamp: s.pyStamp + 1 }));
}
setPython({ run: runOnBoard, upload: writeToBoard });

/** Shows where a program stopped. */
export function showError(p: PyProblem | undefined) {
  if (!p || /^KeyboardInterrupt/.test(p.message) || !S().python) return;
  const path = p.file ? local(p.file) : mainFile() ?? '';
  useStore.setState({ diagnostics: [{ severity: 'ERROR', message: p.message, file: path, line: Math.max(1, p.line), column: 1 }] });
  toast(`${p.file ? `${p.file}:${p.line} ` : ''}${p.message}`, true);
  if (p.line) void openFile(path, p.line);
}
window.ide.on('py.running', (on) => useStore.setState({ pyRunning: on }));
window.ide.on('py.done', showError);

/** Puts MicroPython on a board, after a clear word about what is lost. */
export async function installPython(id: string): Promise<boolean> {
  const before = new Set(S().ports.map((p) => p.address));
  useStore.setState({ busy: 'upload', bottom: 'output' });
  const ok = await guard(async () => { await call('py.install', id, S().port); return true; }); useStore.setState({ busy: '' });
  if (!ok) return false;
  toast(t('pyInstalled'));
  // The board comes back with another port.
  for (let i = 0; i < 24; i++) { const now = S().ports.find((p) => !before.has(p.address)); if (now) { await selectPort(now.address); break; } await new Promise((r) => setTimeout(r, 500)); }
  return true;
}

// ---- editor -----------------------------------------------------------------
const L = monaco.languages, K = L.CompletionItemKind;
const WORDS = 'and as assert async await break class continue def del elif else except False finally for from global if import in is lambda None nonlocal not or pass raise return True try while with yield print len range int float str bytes bytearray list dict tuple set bool min max sum abs round sorted enumerate zip map filter open isinstance input'.split(' ');
registerReference('python');
L.registerCompletionItemProvider('python', { triggerCharacters: ['.'], async provideCompletionItems(m, p) {
  const list = (await reference()).filter((e) => e.python), before = m.getLineContent(p.lineNumber).slice(0, p.column - 1), w = m.getWordUntilPosition(p), range = { startLineNumber: p.lineNumber, endLineNumber: p.lineNumber, startColumn: w.startColumn, endColumn: p.column };
  if (/#/.test(before.replace(/"[^"]*"|'[^']*'/g, ''))) return { suggestions: [] };
  const object = /([A-Za-z_]\w*)\s*\.\s*\w*$/.exec(before)?.[1], src = m.getValue();
  const item = (name: string, e: typeof list[number]) => ({ label: { label: name, description: e.name }, kind: /^[A-Z][a-z]/.test(name) ? K.Class : /\(/.test(e.use[0] ?? '') ? K.Function : K.Constant, insertText: name, detail: e.use[0], documentation: { value: e.about }, range });
  if (object) { const type = new RegExp(`^\\s*${object}\\s*=\\s*(?:\\w+\\.)?([A-Z]\\w*)\\s*\\(`, 'm').exec(src)?.[1]; return { suggestions: list.filter((e) => e.name.startsWith(object + '.') || (type && e.name.startsWith(type + '.'))).map((e) => item(e.name.slice(e.name.indexOf('.') + 1), e)) }; }
  const from = /^\s*from\s+(\w+)\s+import\s+[\w, ]*$/.exec(before)?.[1], modules = [...new Set(list.map((e) => e.name).filter((n) => /^[a-z]\w*\./.test(n)).map((n) => n.split('.')[0]).filter((n) => !/^(str|list|dict|bytes|file|set|tuple)$/.test(n)))];
  if (from) return { suggestions: [...list.filter((e) => e.name.startsWith(from + '.')).map((e) => item(e.name.slice(from.length + 1), e)), ...(from === 'machine' ? list.filter((e) => /^[A-Z]\w*$/.test(e.name)).map((e) => item(e.name, e)) : [])] };
  if (/^\s*import\s+[\w, ]*$/.test(before) || /^\s*from\s+\w*$/.test(before)) return { suggestions: [...modules, 'machine', 'network', 'socket', 'asyncio', 'json', 'os', 'sys', 'gc', 'math', 'random', 'struct'].filter((x, i, l) => l.indexOf(x) === i).map((n) => ({ label: n, kind: K.Module, insertText: n, range })) };
  return { suggestions: [...WORDS.map((n) => ({ label: n, kind: K.Keyword, insertText: n, range })), ...list.filter((e) => !e.name.includes('.')).map((e) => item(e.name, e)), ...modules.map((n) => ({ label: n, kind: K.Module, insertText: n, range }))].filter((x, i, l) => l.findIndex((y) => (typeof y.label === 'string' ? y.label : y.label.label) === (typeof x.label === 'string' ? x.label : x.label.label)) === i) };
} });
