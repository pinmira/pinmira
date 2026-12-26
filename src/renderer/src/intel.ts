// Connects Monaco to clangd (completion, hover, navigation, rename, quick fixes) and runs
// the microcontroller checks from shared/lint.ts.
import { registerReference } from './reference';
import * as monaco from 'monaco-editor';
import { create } from 'zustand';
import type { CodeNote, FileNode } from '../../shared/api';
import { lint, type Lint } from '../../shared/lint';
import { errorText, t, type Key } from './i18n';
import { call, openFile, samePath, toast, useStore } from './store';

interface Intel { status: 'off' | 'loading' | 'ready' | 'failed' | 'missing'; message?: string; notes: Record<string, CodeNote[]>; lints: Lint[] }
export const useIntel = create<Intel>(() => ({ status: 'off', notes: {}, lints: [] }));
const set = useIntel.setState, get = useIntel.getState;
const low = (p: string) => p.replace(/\\/g, '/').toLowerCase();
const SOURCE = /\.(ino|pde|c|cc|cpp|cxx|h|hh|hpp)$/i;
export const LINT_TEXT: Record<Lint['code'], Key> = { 'isr-delay': 'lintIsrDelay', 'isr-serial': 'lintIsrSerial', 'isr-volatile': 'lintVolatile', 'millis-type': 'lintMillisType', 'millis-overflow': 'lintMillisOverflow', 'string-loop': 'lintString' };
export const lintText = (l: Lint) => t(LINT_TEXT[l.code]).replace('{n}', l.name);
export const notesOf = (path: string) => get().notes[low(path)] ?? [];

// ---- keeping clangd up to date ---------------------------------------------
let running = false, again = false, timer: ReturnType<typeof setTimeout>;
export function refreshCode(wait = 700) { clearTimeout(timer); timer = setTimeout(() => void prepare(), wait); }
async function prepare() {
  const { sketch, fqbn, engine, settings, details, busy, useProfile, info } = useStore.getState();
  if (settings?.codeCheck === false) { set({ status: 'off', notes: {} }); return; }
  if (useStore.getState().python) return; // python.ts looks after those.
  if (!sketch || !details || engine.status !== 'ready') return;
  if (busy) { refreshCode(1500); return; }
  if (running) { again = true; return; }
  running = true;
  if (get().status !== 'ready') set({ status: 'loading' });
  try {
    await call('code.prepare', { sketch, fqbn, profile: useProfile ? info?.defaultProfile || undefined : undefined });
    for (const tab of useStore.getState().tabs) if (tab.text !== tab.saved && SOURCE.test(tab.name)) await call('code.sync', tab.path, tab.text);
    set({ status: 'ready', message: undefined });
  } catch (e) {
    const m = errorText(e);
    // A build takes priority and cancels this step; it is simply done again afterwards.
    if (/cancell?ed/i.test(String(e)) || useStore.getState().busy) refreshCode(1500);
    else if (/NOT_TRUSTED/.test(String(e))) set({ status: 'off', notes: {} });
    else if (/NO_CLANGD/.test(String(e))) set({ status: 'missing', message: m });
    // A project that does not build yet keeps the last good state.
    else if (get().status !== 'ready') set({ status: 'failed', message: m });
  }
  running = false;
  if (again) { again = false; refreshCode(200); }
}
const pending = new Map<string, ReturnType<typeof setTimeout>>();
function flush(path: string) {
  const p = pending.get(path);
  if (p === undefined) return;
  clearTimeout(p); pending.delete(path);
  const tab = useStore.getState().tabs.find((x) => x.path === path);
  if (tab) void call('code.sync', path, tab.text);
}
let lintTimer: ReturnType<typeof setTimeout>;
const disk = new Map<string, string>();
function relint() {
  const { tabs } = useStore.getState(), files = new Map([...disk].map(([f, text]) => [low(f), { file: f, text }]));
  for (const x of tabs) if (files.has(low(x.path))) files.set(low(x.path), { file: x.path, text: x.text });
  set({ lints: lint([...files.values()]) });
}
async function readProject() {
  const list: string[] = [], walk = (n: FileNode[], deep: boolean) => { for (const x of n) if (x.dir) { if (deep || x.name === 'src') walk(x.children ?? [], true); } else if (SOURCE.test(x.name)) list.push(x.path); };
  walk(useStore.getState().tree, false);
  const texts = await Promise.all(list.slice(0, 200).map((f) => call('fs.read', f).catch(() => '')));
  disk.clear();
  list.slice(0, 200).forEach((f, i) => disk.set(f, texts[i]));
  relint();
}
useStore.subscribe((s, p) => {
  if (s.sketch !== p.sketch) { disk.clear(); set({ status: 'off', notes: {}, lints: [] }); }
  if (s.tree !== p.tree && !s.python) void readProject();
  if (s.sketch !== p.sketch || s.details !== p.details || s.useProfile !== p.useProfile || s.tree !== p.tree || s.settings?.codeCheck !== p.settings?.codeCheck) refreshCode();
  if (s.tabs === p.tabs) return;
  for (const x of s.tabs) {
    const old = p.tabs.find((y) => y.path === x.path);
    if (old === x || !SOURCE.test(x.name)) continue;
    if (old && old.saved !== x.saved) refreshCode();
    if (old?.text !== x.text) { clearTimeout(pending.get(x.path)); pending.set(x.path, setTimeout(() => flush(x.path), 250)); clearTimeout(lintTimer); lintTimer = setTimeout(relint, 400); }
  }
});
window.ide.on('code.notes', (n) => set((s) => ({ notes: { ...s.notes, [low(n.file)]: n.list } })));
window.ide.on('code.state', (s) => { if (s === 'failed') set({ status: 'failed', message: t('codeStopped') }); });

// ---- Monaco providers ------------------------------------------------------
type Any = any; // LSP results are plain JSON.
type Model = monaco.editor.ITextModel;
const pathOf = (m: Model) => useStore.getState().tabs.find((x) => samePath(x.path, m.uri.fsPath))?.path ?? m.uri.fsPath;
const pos = (p: monaco.Position) => ({ line: p.lineNumber - 1, character: p.column - 1 });
const range = (r: Any): monaco.IRange => ({ startLineNumber: r.start.line + 1, startColumn: r.start.character + 1, endLineNumber: r.end.line + 1, endColumn: r.end.character + 1 });
const lspRange = (r: monaco.IRange) => ({ start: { line: r.startLineNumber - 1, character: r.startColumn - 1 }, end: { line: r.endLineNumber - 1, character: r.endColumn - 1 } });
const text = (d: Any): string => (typeof d === 'string' ? d : d?.value ?? '');
async function ask(method: string, m: Model, params: Record<string, unknown>): Promise<Any> {
  if (get().status === 'off' || get().status === 'missing') return null;
  const f = pathOf(m);
  flush(f);
  try { return await call('code.query', 'textDocument/' + method, f, params); } catch { return null; }
}
/** Peek and rename need a model for files that are not open yet. */
async function locations(list: Any[]): Promise<monaco.languages.Location[]> {
  const out: monaco.languages.Location[] = [];
  for (const l of list) {
    const uri = monaco.Uri.file(monaco.Uri.parse(l.uri).fsPath);
    if (!monaco.editor.getModel(uri)) { const s = await call('fs.read', uri.fsPath).catch(() => undefined); if (s === undefined) continue; if (!monaco.editor.getModel(uri)) monaco.editor.createModel(s, 'cpp', uri); }
    out.push({ uri, range: range(l.range) });
  }
  return out;
}
const K = monaco.languages.CompletionItemKind;
const KIND = [K.Text, K.Text, K.Method, K.Function, K.Constructor, K.Field, K.Variable, K.Class, K.Interface, K.Module, K.Property, K.Unit, K.Value, K.Enum, K.Keyword, K.Snippet, K.Color, K.File, K.Reference, K.Folder, K.EnumMember, K.Constant, K.Struct, K.Event, K.Operator, K.TypeParameter];
const L = monaco.languages, CPP = 'cpp';
L.registerCompletionItemProvider(CPP, {
  triggerCharacters: ['.', '>', ':', '#', '"', '<', '/'],
  async provideCompletionItems(m, p, c) {
    const r = await ask('completion', m, { position: pos(p), context: { triggerKind: c.triggerKind + 1, triggerCharacter: c.triggerCharacter } });
    if (!r) return { suggestions: [] };
    const w = m.getWordUntilPosition(p), own = { startLineNumber: p.lineNumber, endLineNumber: p.lineNumber, startColumn: w.startColumn, endColumn: p.column };
    return {
      incomplete: r.isIncomplete, suggestions: r.items.map((i: Any) => ({
        label: { label: i.label.trim(), description: i.detail }, kind: KIND[i.kind ?? 1], insertText: i.textEdit?.newText ?? i.insertText ?? i.label, filterText: i.filterText, sortText: i.sortText,
        insertTextRules: i.insertTextFormat === 2 ? L.CompletionItemInsertTextRule.InsertAsSnippet : undefined, documentation: { value: text(i.documentation) }, range: i.textEdit ? range(i.textEdit.range) : own,
      })),
    };
  },
});
registerReference(CPP);
L.registerHoverProvider(CPP, { async provideHover(m, p) { const r = await ask('hover', m, { position: pos(p) }); return r ? { contents: [{ value: text(r.contents) }], range: r.range && range(r.range) } : null; } });
L.registerDefinitionProvider(CPP, { async provideDefinition(m, p) { const r = await ask('definition', m, { position: pos(p) }); return r ? locations([r].flat()) : null; } });
L.registerReferenceProvider(CPP, { async provideReferences(m, p) { const r = await ask('references', m, { position: pos(p), context: { includeDeclaration: true } }); return r ? locations(r) : null; } });
L.registerSignatureHelpProvider(CPP, {
  signatureHelpTriggerCharacters: ['(', ','],
  async provideSignatureHelp(m, p) {
    const r = await ask('signatureHelp', m, { position: pos(p) });
    return r?.signatures?.length ? { dispose() {}, value: { activeSignature: r.activeSignature ?? 0, activeParameter: r.activeParameter ?? 0, signatures: r.signatures.map((s: Any) => ({ label: s.label, documentation: { value: text(s.documentation) }, parameters: (s.parameters ?? []).map((x: Any) => ({ label: x.label })) })) } } : null;
  },
});
const symbol = (s: Any): monaco.languages.DocumentSymbol => ({ name: s.name, detail: s.detail ?? '', kind: s.kind - 1, tags: [], range: range(s.range), selectionRange: range(s.selectionRange), children: (s.children ?? []).map(symbol) });
L.registerDocumentSymbolProvider(CPP, { async provideDocumentSymbols(m) { return ((await ask('documentSymbol', m, {})) ?? []).map(symbol); } });
const edits = (r: Any) => (r ?? []).map((e: Any) => ({ range: range(e.range), text: e.newText }));
const options = (o: monaco.languages.FormattingOptions) => ({ options: { tabSize: o.tabSize, insertSpaces: o.insertSpaces } });
L.registerDocumentFormattingEditProvider(CPP, { async provideDocumentFormattingEdits(m, o) { return edits(await ask('formatting', m, options(o))); } });
L.registerDocumentRangeFormattingEditProvider(CPP, { async provideDocumentRangeFormattingEdits(m, r, o) { return edits(await ask('rangeFormatting', m, { range: lspRange(r), ...options(o) })); } });

async function workspaceEdit(r: Any): Promise<monaco.languages.WorkspaceEdit> {
  const all: Record<string, Any[]> = r?.changes ?? Object.fromEntries((r?.documentChanges ?? []).map((d: Any) => [d.textDocument.uri, d.edits]));
  const { sketch, active } = useStore.getState(), out: monaco.languages.IWorkspaceTextEdit[] = [];
  for (const [u, list] of Object.entries(all)) {
    const f = monaco.Uri.parse(u).fsPath;
    if (!sketch || !low(f).startsWith(low(sketch) + '/')) throw new Error(t('renameOutside'));
    await openFile(f); // Changed files are opened, so the user sees and saves them.
    const uri = monaco.Uri.file(f);
    for (let i = 0; i < 20 && !monaco.editor.getModel(uri); i++) await new Promise((ok) => setTimeout(ok, 25));
    for (const e of list) out.push({ resource: uri, versionId: undefined, textEdit: { range: range(e.range), text: e.newText } });
  }
  if (active) useStore.setState({ active });
  return { edits: out };
}
L.registerRenameProvider(CPP, {
  async provideRenameEdits(m, p, newName) {
    try { const f = pathOf(m); flush(f); return await workspaceEdit(await call('code.query', 'textDocument/rename', f, { position: pos(p), newName })); } catch (e) { return { edits: [], rejectReason: errorText(e) }; }
  },
});
L.registerCodeActionProvider(CPP, {
  async provideCodeActions(m, r, c) {
    const near = notesOf(pathOf(m)).filter((n) => n.line <= r.endLineNumber && n.endLine >= r.startLineNumber);
    const diagnostics = near.map((n) => ({ range: { start: { line: n.line - 1, character: n.column - 1 }, end: { line: n.endLine - 1, character: n.endColumn - 1 } }, message: n.raw, code: n.code, source: n.source }));
    const list: Any[] = diagnostics.length ? (await ask('codeAction', m, { range: lspRange(r), context: { diagnostics, only: ['quickfix'] } })) ?? [] : [];
    const actions: monaco.languages.CodeAction[] = [];
    for (const a of list) if (a.edit && Object.keys(a.edit.changes ?? {}).every((u) => samePath(monaco.Uri.parse(u).fsPath, m.uri.fsPath)))
      actions.push({ title: a.title, kind: 'quickfix', diagnostics: c.markers, edit: { edits: Object.values(a.edit.changes ?? {}).flat().map((e: Any) => ({ resource: m.uri, versionId: undefined, textEdit: { range: range(e.range), text: e.newText } })) } });
    return { actions, dispose() {} };
  },
});
/** "Go to definition" into another file opens it as a tab. */
monaco.editor.registerEditorOpener({
  openCodeEditor(_from, uri, at) {
    const line = at ? ('lineNumber' in at ? at.lineNumber : at.startLineNumber) : undefined, column = at ? ('column' in at ? at.column : at.startColumn) : 1;
    openFile(uri.fsPath, line, column).catch((e) => toast(errorText(e), true));
    return true;
  },
});
