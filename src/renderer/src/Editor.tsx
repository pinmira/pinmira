import * as monaco from 'monaco-editor';
import EditorWorker from 'monaco-editor/editor/editor.worker.js?worker';
import { runSelection } from './python';
import { useEffect, useRef } from 'react';
import { movePoints, togglePoint, useDebug } from './debug';
import { t as text } from './i18n';
import { Icon } from './icons';
import { lintText, useIntel } from './intel';
import { LessonView } from './Learn';
import { call, closeTab, editText, samePath, splitView, themeOf, toast, useStore } from './store';

self.MonacoEnvironment = { getWorker: () => new EditorWorker() };
monaco.editor.defineTheme('pinmira-dark', { base: 'vs-dark', inherit: true, rules: [{ token: 'keyword', foreground: 'f0a35e' }, { token: 'number', foreground: '8fd0a0' }, { token: 'string', foreground: 'd9c27a' }, { token: 'comment', foreground: '7a7584', fontStyle: 'italic' }, { token: 'keyword.directive', foreground: 'c58bf2' }], colors: { 'editor.background': '#17161b', 'editorGutter.background': '#17161b', 'editorLineNumber.foreground': '#5d5966', 'editorLineNumber.activeForeground': '#f0a35e', 'editorCursor.foreground': '#f0a35e', 'editor.lineHighlightBorder': '#00000000', 'editor.lineHighlightBackground': '#1f1d24', 'editor.selectionBackground': '#5a3f2a88' } });
monaco.editor.defineTheme('pinmira-light', { base: 'vs', inherit: true, rules: [{ token: 'keyword', foreground: '9a4a12' }, { token: 'number', foreground: '1f6b3a' }, { token: 'string', foreground: '7a5c00' }, { token: 'comment', foreground: '7d716a', fontStyle: 'italic' }, { token: 'keyword.directive', foreground: '7a3aa8' }], colors: { 'editor.background': '#fffdfb', 'editorGutter.background': '#fffdfb', 'editorLineNumber.foreground': '#a89b92', 'editorLineNumber.activeForeground': '#a9551f', 'editorCursor.foreground': '#a9551f', 'editor.lineHighlightBorder': '#00000000', 'editor.lineHighlightBackground': '#f8f1ea' } });

const LANG: Record<string, string> = { ino: 'cpp', pde: 'cpp', c: 'cpp', cc: 'cpp', cpp: 'cpp', cxx: 'cpp', h: 'cpp', hpp: 'cpp', json: 'json', yaml: 'yaml', yml: 'yaml', md: 'markdown', py: 'python', html: 'html', css: 'css', js: 'javascript', ts: 'typescript', xml: 'xml', ini: 'ini' };
const models = new Map<string, monaco.editor.ITextModel>();
/** The text of an open file. All editors of a file share it. */
function modelOf(path: string): monaco.editor.ITextModel | undefined {
  const have = models.get(path), t = useStore.getState().tabs.find((x) => x.path === path);
  if (have || !t) return have;
  const uri = monaco.Uri.file(t.path), m = monaco.editor.getModel(uri) ?? monaco.editor.createModel(t.text, LANG[t.name.split('.').pop()!.toLowerCase()] ?? 'plaintext', uri);
  if (m.getValue() !== t.text) m.setValue(t.text);
  m.onDidChangeContent(() => editText(path, m.getValue()));
  models.set(path, m);
  return m;
}
const views = new Map<string, monaco.editor.ICodeEditorViewState | null>();
/** Changes an open file so that Ctrl+Z takes it back. Only the lines that differ are touched. */
export function replaceText(path: string, text: string) {
  const m = modelOf(path); if (!m) return; const old = m.getValue(); let a = 0, b = 0; while (a < old.length && old[a] === text[a]) a++; while (b < old.length - a && b < text.length - a && old[old.length - 1 - b] === text[text.length - 1 - b]) b++;
  const p = m.getPositionAt(a), q = m.getPositionAt(old.length - b); m.pushStackElement(); m.pushEditOperations([], [{ range: new monaco.Range(p.lineNumber, p.column, q.lineNumber, q.column), text: text.slice(a, text.length - b) }], () => null); m.pushStackElement();
}

const LOOK: monaco.editor.IStandaloneEditorConstructionOptions = { automaticLayout: true, glyphMargin: true, minimap: { enabled: false }, tabSize: 2, scrollBeyondLastLine: false, fontFamily: 'Cascadia Code, Consolas, monospace', renderWhitespace: 'selection', bracketPairColorization: { enabled: true }, padding: { top: 8 } };
/** A second view of an open file. It shares the text with the first editor, so both change together. */
function Second() {
  const { tabs, second, settings } = useStore(), host = useRef<HTMLDivElement>(null), ed = useRef<monaco.editor.IStandaloneCodeEditor>(undefined);
  useEffect(() => {
    const e = ed.current = monaco.editor.create(host.current!, { ...LOOK, model: null, glyphMargin: false });
    return () => e.dispose();
  }, []);
  useEffect(() => { const m = second && modelOf(second); if (m && ed.current?.getModel() !== m) ed.current?.setModel(m); }, [second, tabs.length]);
  useEffect(() => { ed.current?.updateOptions({ fontSize: settings?.fontSize ?? 14 }); }, [settings?.fontSize]);
  return <div className="editor second"><div className="tabs"><select aria-label={text('split')} value={second} onChange={(e) => useStore.setState({ second: e.target.value })}>{tabs.map((x) => <option key={x.path} value={x.path}>{x.name}</option>)}</select><span className="grow" /><button className="ib" title={text('close')} aria-label={text('close')} onClick={() => useStore.setState({ second: undefined })}><Icon name="close" size={14} /></button></div><div className="code" ref={host} /></div>;
}
/** The last commit on the left, the text of now on the right; the right side can be edited. */
function Diff() {
  const { diff, settings } = useStore(), host = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!diff) return;
    const lang = LANG[diff.name.split('.').pop()!.toLowerCase()] ?? 'plaintext', old = monaco.editor.createModel(diff.old, lang), gone = diff.gone ? monaco.editor.createModel('', lang) : undefined, now = gone ?? modelOf(diff.path);
    const e = monaco.editor.createDiffEditor(host.current!, { ...LOOK, originalEditable: false, readOnly: !!diff.gone, renderSideBySide: true, fontSize: settings?.fontSize ?? 14 });
    if (now) e.setModel({ original: old, modified: now });
    return () => { e.dispose(); old.dispose(); gone?.dispose(); };
  }, [diff]);
  return <div className="editor diff"><div className="tabs"><span className="tab on">{diff!.name} · {text('gitCompare')}</span><span className="grow" /><button className="ib" title={text('close')} aria-label={text('close')} onClick={() => useStore.setState({ diff: undefined })}><Icon name="close" size={14} /></button></div><div className="code" ref={host} /></div>;
}

export function EditorArea() {
  const host = useRef<HTMLDivElement>(null);
  const ed = useRef<monaco.editor.IStandaloneCodeEditor>(undefined);
  const shown = useRef<string>(undefined);
  const { tabs, active, jump, diagnostics, settings, second, diff, lesson } = useStore();

  useEffect(() => {
    const e = monaco.editor.create(host.current!, { ...LOOK, model: null });
    ed.current = e;
    e.onDidChangeCursorPosition((p) => useStore.setState({ cursor: { line: p.position.lineNumber, column: p.position.column } }));
    e.onMouseDown((m) => { const line = m.target.position?.lineNumber; if (shown.current && line && (m.target.type === monaco.editor.MouseTargetType.GUTTER_GLYPH_MARGIN || m.target.type === monaco.editor.MouseTargetType.GUTTER_LINE_NUMBERS)) togglePoint(shown.current, line); });
    return () => { e.dispose(); for (const m of models.values()) m.dispose(); models.clear(); views.clear(); };
  }, []);

  useEffect(() => { // The menu keeps the names it was given, so a new language needs new entries.
    const e = ed.current; if (!e) return;
    const word = () => { const s = e.getSelection(), m = e.getModel(); return s && m ? m.getValueInRange(s).trim() || (m.getWordAtPosition(s.getStartPosition())?.word ?? '') : ''; };
    const list = [
      e.addAction({ id: 'reference', label: text('reference'), contextMenuGroupId: 'z', keybindings: [monaco.KeyMod.CtrlCmd | monaco.KeyMod.Shift | monaco.KeyCode.KeyF], run: () => { const q = word(); if (q) void call('shell.open', `https://www.arduino.cc/search?q=${encodeURIComponent(q)}&tab=reference`); } }),
      e.addAction({ id: 'markdown', label: text('copyMarkdown'), contextMenuGroupId: '9_cutcopypaste', keybindings: [monaco.KeyMod.CtrlCmd | monaco.KeyMod.Shift | monaco.KeyCode.KeyC], run: () => { const s = e.getSelection(), m = e.getModel(); if (m) void call('app.copy', `\`\`\`${m.getLanguageId() === 'python' ? 'python' : 'cpp'}\n` + (s && !s.isEmpty() ? m.getValueInRange(s) : m.getValue()).trimEnd() + '\n```\n').then(() => toast(text('copied'))); } }),
      e.addAction({ id: 'runSelection', label: text('runSelection'), contextMenuGroupId: '1_modification', precondition: 'editorLangId == python', keybindings: [monaco.KeyMod.Shift | monaco.KeyCode.Enter], run: () => { const s = e.getSelection(), m = e.getModel(); if (m) void runSelection(s && !s.isEmpty() ? m.getValueInRange(new monaco.Range(s.startLineNumber, 1, s.endColumn === 1 ? s.endLineNumber - 1 : s.endLineNumber, 1e5)) : ''); } }),
      e.addAction({ id: 'tidy', label: text('tidy'), contextMenuGroupId: '1_modification', keybindings: [monaco.KeyMod.CtrlCmd | monaco.KeyCode.KeyT], run: () => e.getAction('editor.action.formatDocument')?.run() }),
    ];
    return () => { for (const x of list) x.dispose(); };
  }, [settings?.language]);

  useEffect(() => {
    for (const t of tabs) {
      const m = modelOf(t.path);
      if (m && m.getValue() !== t.text) m.setValue(t.text); // Reloaded from disk.
    }
    for (const [p, m] of models) if (!tabs.some((t) => t.path === p)) { if (shown.current === p) { ed.current?.setModel(null); shown.current = undefined; } m.dispose(); models.delete(p); views.delete(p); }
    const e = ed.current;
    if (e && active && shown.current !== active) {
      if (shown.current) views.set(shown.current, e.saveViewState());
      e.setModel(models.get(active) ?? null);
      const v = views.get(active);
      if (v) e.restoreViewState(v);
      shown.current = active;
      e.focus();
    }
  }, [tabs, active]);

  useEffect(() => {
    if (!jump || jump.path !== active || !ed.current?.getModel()) return;
    ed.current.setPosition({ lineNumber: jump.line, column: jump.column });
    ed.current.revealLineInCenter(jump.line);
    ed.current.focus();
  }, [jump, active]);

  useEffect(() => {
    for (const [p, m] of models) monaco.editor.setModelMarkers(m, 'build', diagnostics.filter((d) => samePath(d.file, p)).map((d) => {
      const line = Math.min(Math.max(d.line, 1), m.getLineCount()), col = Math.max(d.column, 1), w = m.getWordAtPosition({ lineNumber: line, column: col });
      return { message: d.message, severity: /error/i.test(d.severity) ? monaco.MarkerSeverity.Error : /warn/i.test(d.severity) ? monaco.MarkerSeverity.Warning : monaco.MarkerSeverity.Info, startLineNumber: line, startColumn: w?.startColumn ?? col, endLineNumber: line, endColumn: w?.endColumn ?? m.getLineMaxColumn(line) };
    }));
  }, [diagnostics, tabs]);

  const { notes, lints } = useIntel();
  useEffect(() => {
    for (const [p, m] of models) {
      // The build already marks this line, so do not say the same thing twice.
      const built = new Set(diagnostics.filter((d) => samePath(d.file, p) && /error/i.test(d.severity)).map((d) => d.line));
      const list: monaco.editor.IMarkerData[] = (notes[p.replace(/\\/g, '/').toLowerCase()] ?? []).filter((n) => !(n.severity === 'ERROR' && built.has(n.line))).map((n) => ({ message: n.message, source: n.source === 'clang' ? undefined : n.source, code: n.code || undefined, severity: n.severity === 'ERROR' ? monaco.MarkerSeverity.Error : n.severity === 'WARNING' ? monaco.MarkerSeverity.Warning : monaco.MarkerSeverity.Info, startLineNumber: n.line, startColumn: n.column, endLineNumber: n.endLine, endColumn: n.endColumn }));
      for (const l of lints) if (samePath(l.file, p)) list.push({ message: lintText(l), source: text('boardCheck'), severity: monaco.MarkerSeverity.Warning, startLineNumber: l.line, startColumn: l.column, endLineNumber: l.line, endColumn: l.column + l.name.length });
      monaco.editor.setModelMarkers(m, 'code', list);
    }
  }, [notes, lints, diagnostics, tabs, settings?.language]);

  const { points, at, status } = useDebug();
  const marks = useRef(new Map<string, string[]>()), typed = useRef(false);
  useEffect(() => {
    if (typed.current) return;
    for (const [p, m] of models) {
      const list: monaco.editor.IModelDeltaDecoration[] = points.filter((x) => x.file === p).map((x) => ({ range: new monaco.Range(x.line, 1, x.line, 1), options: { glyphMarginClassName: 'bpmark', stickiness: 1 } }));
      if (at && status === 'paused' && samePath(at.file, p)) list.push({ range: new monaco.Range(at.line, 1, at.line, 1), options: { isWholeLine: true, className: 'stopline', glyphMarginClassName: 'stopmark' } });
      marks.current.set(p, m.deltaDecorations(marks.current.get(p) ?? [], list));
    }
  }, [points, at, status, tabs.length, active]);
  useEffect(() => { // Lines added or removed above a breakpoint move it.
    const m = active && models.get(active);
    if (!m) return;
    const s = m.onDidChangeContent(() => {
      const mine = useDebug.getState().points.filter((x) => x.file === active);
      if (!mine.length) return;
      const lines = m.getAllDecorations().filter((d) => d.options.glyphMarginClassName === 'bpmark').map((d) => d.range.startLineNumber);
      if (lines.length && lines.slice().sort().join() !== mine.map((x) => x.line).sort().join()) { typed.current = true; movePoints(active, lines); typed.current = false; }
    });
    return () => s.dispose();
  }, [active, tabs.length]);

  useEffect(() => {
    const look = themeOf(settings); monaco.editor.setTheme(look.strong ? (look.light ? 'hc-light' : 'hc-black') : look.light ? 'pinmira-light' : 'pinmira-dark');
    ed.current?.updateOptions({ fontSize: settings?.fontSize ?? 14, quickSuggestions: settings?.suggest !== false, suggestOnTriggerCharacters: settings?.suggest !== false });
  }, [settings]);

  return (
    <>
    <div className="editor" style={{ display: diff || lesson ? 'none' : undefined }}>
      <div className="tabs" role="tablist">
        {tabs.map((t) => (
          <div key={t.path} role="tab" aria-selected={t.path === active} className={t.path === active ? 'tab on' : 'tab'} title={t.path}
            onClick={() => useStore.setState({ active: t.path, diff: undefined })} onAuxClick={(e) => { if (e.button === 1) closeTab(t.path); }}>
            {t.name}{t.text !== t.saved && <i className="dirty" />}
            <button className="x" onClick={(e) => { e.stopPropagation(); closeTab(t.path); }}><Icon name="close" size={13} /></button>
          </div>
        ))}
        {active && <><span className="grow" /><button className={second ? 'ib on' : 'ib'} title={text('split')} aria-label={text('split')} onClick={() => void splitView()}><Icon name="split" size={16} /></button></>}
      </div>
      <div className="code" ref={host} style={{ visibility: active ? 'visible' : 'hidden' }} />
    </div>
    {lesson ? <LessonView /> : diff ? <Diff /> : second && tabs.some((x) => x.path === second) ? <Second /> : null}
    </>
  );
}
