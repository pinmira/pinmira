import { parts } from '../../shared/tone';
import { create } from 'zustand';
import type {
  BoardDetails, BoardItem, Bridge, CompileResult, Diagnostic, EngineState, FileNode, PortInfo, Progress, SerialState,
  Settings, SketchInfo, SymbolItem,
} from '../../shared/api';
import { mismatch } from '../../shared/boards';
import { errorText, setLanguage, t } from './i18n';
import { isPython, mainOf } from '../../shared/python';
import { stream } from './stream';

declare global { interface Window { ide: Bridge } }
export const call = window.ide.call;

export type Panel = 'files' | 'search' | 'boards' | 'libraries' | 'debug' | 'lab' | 'memory' | 'pins' | 'git' | 'examples' | 'learn' | 'settings';
export type Bottom = 'output' | 'problems' | 'monitor' | 'plotter';
export interface Tab { path: string; name: string; text: string; saved: string }
export interface Ask { title: string; /** Label of the button that goes on. */ yes: string; bad?: boolean; fields: { name: string; label: string; secret: boolean }[]; done: (values?: Record<string, string>) => void }
export interface Toast { id: number; text: string; bad: boolean }

interface State {
  settings?: Settings; engine: EngineState; sketch?: string; info?: SketchInfo; tree: FileNode[]; tabs: Tab[]; active?: string;
  /** Asks the editor to move to a position; the counter makes repeated jumps to one place work. */
  jump?: { path: string; line: number; column: number; n: number };
  panel: Panel | null; bottom: Bottom | null; picker: boolean;
  boards: BoardItem[]; ports: PortInfo[]; fqbn: string; port: string; programmer: string; details?: BoardDetails;
  output: { text: string; error: boolean }[]; progress: Record<string, Progress>; busy: '' | 'build' | 'upload';
  result?: CompileResult; previous?: CompileResult; symbols?: SymbolItem[]; symbolError?: string; diagnostics: Diagnostic[];
  /** A newer version of the app. */ update?: string; /** Search text handed to the library panel. */ findLibrary?: string;
  serial: SerialState; toasts: Toast[]; ask?: Ask; /** Old text of a file, shown beside the new one. */ diff?: { path: string; name: string; old: string; gone?: boolean }; /** File in the second editor. */ second?: string; /** The open lesson. */ lesson?: string; useProfile: boolean; /** The project is written in MicroPython. */ python: boolean; /** A program runs on the board under our control. */ pyRunning: boolean; /** Grows when the files on the board have changed. */ pyStamp: number; /** The window that puts MicroPython on a board is open. */ pyPackage?: boolean; pyInstall?: boolean; cursor: { line: number; column: number };
}
export const useStore = create<State>(() => ({
  engine: { status: 'starting' }, tree: [], tabs: [], panel: 'files', bottom: 'output', picker: false, boards: [], ports: [], fqbn: '', port: '', programmer: '',
  output: [], progress: {}, busy: '', diagnostics: [], serial: { open: false, path: '', dropped: 0, total: 0 }, toasts: [], useProfile: false, python: false, pyRunning: false, pyStamp: 0, cursor: { line: 1, column: 1 },
}));
const set = useStore.setState, get = useStore.getState;

let toastId = 0;
export function toast(text: string, bad = false) {
  const id = ++toastId;
  set((s) => ({ toasts: [...s.toasts, { id, text, bad }].slice(-4) }));
  setTimeout(() => set((s) => ({ toasts: s.toasts.filter((x) => x.id !== id) })), bad ? 9000 : 4000);
}
/** Runs an action and shows its error, if any. Returns undefined on failure. */
export async function guard<T>(f: () => Promise<T>): Promise<T | undefined> {
  try { return await f(); } catch (e) { toast(errorText(e), true); return undefined; }
}
/** A yes or no question in the app's own window. The button says what will happen. */
export const sure = (title: string, yes: string, bad = true) => new Promise<boolean>((ok) => { get().ask?.done(); set({ ask: { title, yes, bad, fields: [], done: (v) => { set({ ask: undefined }); ok(!!v); } } }); });
/** Text as the editor keeps it: one kind of line end and no byte order mark, so opening a file is no change. */
export const forEditor = (s: string) => { const t = s.replace(/^\ufeff/, ''), crlf = (t.match(/\r\n/g) ?? []).length, all = (t.match(/\n/g) ?? []).length; return crlf === 0 && !t.includes('\r') ? t : crlf === all && !/\r(?!\n)/.test(t) ? t : t.replace(/\r\n?|\n/g, crlf * 2 > all ? '\r\n' : '\n'); };
export const baseFqbn = (f: string) => f.split(':').slice(0, 3).join(':');
export const samePath = (a: string, b: string) => a.replace(/\\/g, '/').toLowerCase() === b.replace(/\\/g, '/').toLowerCase();

// ---- settings --------------------------------------------------------------
const night = matchMedia('(prefers-color-scheme: dark)');
/** Light or dark, and whether with strong contrast. */
export const themeOf = (s?: Pick<Settings, 'theme'>) => { const x = s?.theme ?? 'dark'; return { light: x === 'system' ? !night.matches : /light/.test(x), strong: x.startsWith('contrast') }; };
function look(s: Settings) { const x = themeOf(s), d = document.documentElement.dataset; d.theme = x.light ? 'light' : 'dark'; if (x.strong) d.contrast = ''; else delete d.contrast; }
night.addEventListener('change', () => { const s = useStore.getState().settings; if (s?.theme === 'system') { look(s); useStore.setState({ settings: { ...s } }); } });
export const zoom = (way: 1 | -1 | 0) => saveSettings(() => call('settings.zoom', way));
export async function saveSettings(patch: Partial<Settings> | (() => Promise<Settings>)) {
  const s = await guard(typeof patch === 'function' ? patch : () => call('settings.set', patch));
  if (!s) return;
  setLanguage(s.language, await call('lang.texts', s.language));
  look(s);
  set({ settings: s });
}

// ---- project and files -----------------------------------------------------
let draftTimer: ReturnType<typeof setTimeout> | undefined;
/** The project whose kept text is back in the tabs. Before that, storing would erase it. */
let draftsOf: string | undefined;
/** Unsaved text is stored shortly after each change, so closing or crashing loses nothing. */
export async function saveDrafts() {
  clearTimeout(draftTimer); draftTimer = undefined;
  const { sketch, tabs } = get();
  if (sketch && draftsOf === sketch) await call('drafts.set', sketch, Object.fromEntries(tabs.filter((x) => x.text !== x.saved).map((x) => [x.path, { text: x.text, base: x.saved }]))).catch(() => {});
}
useStore.subscribe((s, p) => { if (s.tabs !== p.tabs && s.sketch && s.sketch === p.sketch && s.tabs.length) { clearTimeout(draftTimer); draftTimer = setTimeout(() => void saveDrafts(), 300); if (s.settings?.autoSave) { clearTimeout(autoTimer); autoTimer = setTimeout(() => void autoSave(), 1000); } } });
let autoTimer: ReturnType<typeof setTimeout> | undefined;
/** Never asks: a file that another program changed stays unsaved until the user saves it. */
async function autoSave() {
  if (!get().settings?.autoSave) return;
  for (const tab of get().tabs) if (tab.text !== tab.saved) await call('fs.write', tab.path, tab.text, tab.saved).then(() => set((s) => ({ tabs: s.tabs.map((x) => (x.path === tab.path ? { ...x, saved: tab.text } : x)) })), () => {});
}
window.addEventListener('beforeunload', () => { if (draftTimer) void saveDrafts(); });

let opening = 0;
export async function openSketch(dir: string) {
  if (get().busy === 'upload') { toast(t('busyUpload'), true); return; } // The board would get a half written program.
  await saveDrafts();
  const mine = ++opening, late = () => mine !== opening; // A newer project was opened in the meantime.
  if (get().busy === 'build') await call('build.cancel');
  draftsOf = undefined;
  await guard(async () => {
    let tree = await call('fs.tree', dir);
    // Projects of the first years end in .pde; the tools of today warn about it.
    const old = tree.find((n) => !n.dir && /\.pde$/i.test(n.name)); if (old && !tree.some((n) => /\.ino$/i.test(n.name)) && await sure(t('pdeAsk'), t('pdeYes'), false)) { for (const n of tree.filter((x) => !x.dir && /\.pde$/i.test(x.name))) await call('fs.rename', n.path, n.path.replace(/\.pde$/i, '.ino')); tree = await call('fs.tree', dir); }
    const saved = get().settings?.boards[dir];
    if (dir !== get().sketch && !get().serial.open) stream.clear(); // Output of another project would only confuse.
    set({ sketch: dir, tree, tabs: [], active: undefined, diff: undefined, second: undefined, lesson: undefined, info: undefined, result: undefined, previous: undefined, symbols: undefined, diagnostics: [], useProfile: false, python: isPython(tree.filter((n) => !n.dir).map((n) => n.name)), panel: 'files' });
    await saveSettings({ recent: [dir, ...(get().settings?.recent ?? []).filter((x) => x !== dir)].slice(0, 12) });
    await refreshSketch();
    if (late()) return;
    if (!(await trusted())) toast(t('untrusted'), true);
    const info = get().info;
    if (late()) return;
    if (saved?.port) set({ port: saved.port }); // Also without a board, as in a MicroPython project.
    if (saved?.fqbn) { set({ port: saved.port || get().port, programmer: saved.programmer ?? '' }); await selectBoard(saved.fqbn); }
    await projectDefaults();
    if (late()) return;
    const main = info?.mainFile ?? tree.find((n) => n.name.endsWith('.ino'))?.path ?? tree.find((n) => n.name === mainOf(tree.filter((x) => !x.dir).map((x) => x.name)))?.path;
    if (main) await openFile(main);
    const drafts = Object.entries(await call('drafts.get', dir));
    for (const [path, d] of drafts) {
      const { text, base } = typeof d === 'string' ? { text: d as string, base: '' } : d, disk = await call('fs.read', path).then(forEditor, () => undefined);
      if (late()) return;
      // `base` stays the saved text: if the file changed meanwhile, saving asks first. A file that is gone comes back when it is saved.
      if (text !== disk) set((s) => { const have = s.tabs.find((x) => samePath(x.path, path)), tab = { path: have?.path ?? path, name: path.split(/[\\/]/).pop()!, text, saved: disk === undefined ? '' : base }; return { tabs: have ? s.tabs.map((x) => (x === have ? tab : x)) : [...s.tabs, tab] }; });
    }
    draftsOf = dir;
    if (get().tabs.some((x) => x.text !== x.saved)) toast(t('draftsBack'));
    if (main && drafts.length) await openFile(main);
  });
}
/** Takes board, port and pinned versions from the project file. Runs once per project, as soon as the engine can read it. */
let defaultsOf: string | undefined;
async function projectDefaults() {
  const { sketch, info, settings } = get();
  if (!sketch || !info || defaultsOf === sketch) return;
  defaultsOf = sketch;
  const saved = settings?.boards[sketch];
  set({ useProfile: !!info.defaultProfile });
  if (saved?.fqbn) return;
  set({ port: saved?.port || info.defaultPort || get().port, programmer: '' });
  const fqbn = info.profiles.find((p) => p.name === info.defaultProfile)?.fqbn || info.defaultFqbn || get().fqbn;
  if (fqbn) await selectBoard(fqbn);
}
/** Projects with risky build settings are used only after the user agreed. */
export async function trusted(): Promise<boolean> {
  const { sketch, info } = get();
  if (!sketch || !info?.risks.length) return true;
  if (!(await call('sketch.trust', sketch))) return false;
  await refreshSketch();
  return true;
}
export function nextTab(way: 1 | -1) { const { tabs, active } = get(), i = tabs.findIndex((x) => x.path === active); if (tabs.length > 1) set({ active: tabs[(i + way + tabs.length) % tabs.length].path, diff: undefined }); }
export async function saveAs() { const d = get().sketch; if (!d || !(await saveAll())) return; const to = await guard(() => call('sketch.saveAs', d)); if (to) await openSketch(to); }
export async function archive() { const d = get().sketch; if (!d || !(await saveAll())) return; const f = await guard(() => call('sketch.archive', d)); if (f) toast(`${t('saved')}: ${f}`); }
/** Adds the header files of a library on top of the main file, after the ones that are there. */
export async function includeLibrary(files: string[]) {
  const main = get().info?.mainFile; if (!main) { toast(t('needProject'), true); return; }
  await openFile(main);
  const tab = get().tabs.find((x) => samePath(x.path, main)); if (!tab) return;
  const add = files.filter((f) => !new RegExp(`^\\s*#\\s*include\\s*[<"]${f.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}[>"]`, 'm').test(tab.text)); if (!add.length) { toast(t('includeHave')); return; }
  const nl = tab.text.includes('\r\n') ? '\r\n' : '\n', lines = tab.text.split(nl), last = lines.findLastIndex((l) => /^\s*#\s*include/.test(l)), at = last >= 0 ? last + 1 : Math.max(0, lines.findIndex((l) => l.trim() && !l.trim().startsWith('//')));
  lines.splice(at, 0, ...add.map((f) => `#include <${f}>`), ...(last < 0 ? [''] : []));
  editText(tab.path, lines.join(nl)); toast(add.map((f) => `#include <${f}>`).join(' '));
}
/** Opens a copy of an example, so the original stays as it is. */
export async function openExample(from: string) { if (from.startsWith('project:')) { await openSketch(from.slice(8)); return; } const d = await guard(() => call('fs.example', from, get().fqbn)); if (d) await openSketch(d); }
export async function refreshSketch() {
  const dir = get().sketch;
  if (!dir) return;
  await guard(async () => set({ tree: await call('fs.tree', dir) }));
  if (get().engine.status === 'ready' && !get().python) {
    try { const info = await call('sketch.load', dir); if (get().sketch !== dir) return; set({ info }); } catch (e) { if (get().sketch !== dir) return; set({ info: undefined }); if (!get().tabs.length) toast(errorText(e), true); }
  }
  // Pick up changes made by other programs, but never overwrite unsaved edits.
  for (const tab of get().tabs) {
    if (tab.text !== tab.saved) continue;
    const text = await call('fs.read', tab.path).then(forEditor, () => undefined);
    if (text !== undefined && text !== tab.saved) {
      set((s) => ({ tabs: s.tabs.map((x) => (x.path === tab.path && x.text === x.saved ? { ...x, text, saved: text } : x)) }));
    }
  }
}
/** Follows a file or folder that was renamed; `to` empty: it was deleted. */
export function movedTabs(from: string, to?: string) {
  const inside = (p: string) => samePath(p, from) || /^[\\/]/.test(p.slice(from.length)) && samePath(p.slice(0, from.length), from), move = (p?: string) => (p && inside(p) ? to && to + p.slice(from.length) : p);
  set((s) => ({ tabs: s.tabs.flatMap((x) => { const path = move(x.path); return path ? [{ ...x, path, name: path.split(/[\\/]/).pop()! }] : []; }), active: move(s.active), second: move(s.second), diff: s.diff && move(s.diff.path) !== s.diff.path ? undefined : s.diff }));
  if (!get().active) set((s) => ({ active: s.tabs[0]?.path }));
}
export async function openFile(path: string, line?: number, column = 1) {
  const have = get().tabs.find((x) => samePath(x.path, path));
  if (!have) {
    const raw = await guard(() => call('fs.read', path));
    if (raw === undefined) return;
    const text = forEditor(raw);
    set((s) => (s.tabs.some((x) => samePath(x.path, path)) ? {} : { tabs: [...s.tabs, { path, name: path.split(/[\\/]/).pop()!, text, saved: text }] }));
  }
  const p = have?.path ?? path;
  set((s) => ({ active: p, diff: undefined, lesson: undefined, jump: line ? { path: p, line, column, n: (s.jump?.n ?? 0) + 1 } : s.jump }));
}
export function editText(path: string, text: string) {
  set((s) => ({ tabs: s.tabs.map((x) => (x.path === path ? { ...x, text } : x)) }));
}
export async function saveFile(path: string): Promise<boolean> {
  const tab = get().tabs.find((x) => x.path === path);
  if (!tab || tab.text === tab.saved) return true;
  const text = tab.text;
  return (await guard(async () => {
    try { await call('fs.write', path, text, tab.saved); } catch (e) {
      if (!/CHANGED_ON_DISK/.test(String(e))) throw e;
      if (!(await sure(`${tab.name}: ${t('conflictAsk')}`, t('overwrite')))) return false;
      await call('fs.write', path, text);
    }
    set((s) => ({ tabs: s.tabs.map((x) => (x.path === path ? { ...x, saved: text } : x)) }));
    return true;
  })) ?? false;
}
export async function saveAll(): Promise<boolean> {
  for (const x of get().tabs) if (!(await saveFile(x.path))) return false;
  return true;
}
/** Shows a second file beside the first: the .h of a .cpp, the .cpp of a .h, or the file itself. */
export async function splitView() {
  const { second, active, tree } = get();
  if (second) { set({ second: undefined }); return; }
  if (!active) return;
  const other = active.replace(/\.(cpp|c|ino)$/i, '.h'), pair = other !== active ? [other] : [active.replace(/\.h$/i, '.cpp'), active.replace(/\.h$/i, '.c')];
  const find = (n: FileNode[]): string | undefined => { for (const x of n) { if (pair.some((p) => samePath(p, x.path))) return x.path; const c = x.children && find(x.children); if (c) return c; } return undefined; };
  const path = find(tree) ?? active;
  await openFile(path); set({ active, second: get().tabs.find((x) => samePath(x.path, path))?.path ?? active });
}
export async function closeTab(path: string) {
  const tab = get().tabs.find((x) => x.path === path);
  if (!tab || (tab.text !== tab.saved && !(await sure(`${tab.name}: ${t('unsavedAsk')}`, t('discard'))))) return;
  const { tabs, active } = get(), i = tabs.findIndex((x) => x.path === path);
  if (i < 0) return;
  const rest = tabs.filter((x) => x.path !== path);
  set({ tabs: rest, ...(get().second === path ? { second: undefined } : {}), ...(get().diff?.path === path ? { diff: undefined } : {}), active: active === path ? rest[Math.min(i, rest.length - 1)]?.path : active });
  void saveDrafts();
}

// ---- boards ----------------------------------------------------------------
async function rememberBoard() {
  const { sketch, fqbn, port, programmer, settings } = get();
  if (sketch && settings) await saveSettings({ boards: { ...settings.boards, [sketch]: { fqbn, port, programmer } } });
}
export async function loadBoards() { const boards = await guard(() => call('boards.all')); if (boards) set({ boards }); }
export async function selectBoard(fqbn: string) {
  if (get().engine.status !== 'ready') { set({ fqbn }); return; }
  try {
    const details = await call('boards.details', fqbn);
    set((s) => ({ fqbn, details, programmer: details.programmers.some((p) => p.id === s.programmer) ? s.programmer : '' }));
  } catch (e) { set({ fqbn, details: undefined }); toast(errorText(e), true); }
  await rememberBoard();
}
export async function setOption(option: string, value: string) {
  const { details, fqbn } = get();
  if (!details) return;
  const base = baseFqbn(fqbn);
  // Keep only choices that differ from the default, so the board name stays short.
  const chosen = new Map(fqbn.slice(base.length + 1).split(',').filter(Boolean).map((x) => x.split('=') as [string, string]));
  chosen.set(option, value);
  await selectBoard(`${base}:${[...chosen].map(([k, v]) => `${k}=${v}`).join(',')}`);
}
export async function selectPort(port: string) { set({ port }); await rememberBoard(); }
export async function selectProgrammer(programmer: string) { set({ programmer }); await rememberBoard(); }

/** What Run and Write do in a MicroPython project; python.ts puts it here. */
let python = { run: async () => {}, upload: async () => {} };
export const setPython = (p: typeof python) => { python = p; };

// ---- build and upload ------------------------------------------------------
const say = (text: string, error = false) => set((s) => ({ output: [...s.output, { text, error }].slice(-5000) }));
/** The pinned versions that are in use, if any. */
export const profile = () => { const s = get(); return s.useProfile ? s.info?.defaultProfile || undefined : undefined; };

export async function build(opts: { clean?: boolean; debug?: boolean } = {}): Promise<CompileResult | undefined> {
  if (get().python) { await python.run(); return undefined; }
  const { sketch, fqbn, busy, settings } = get();
  if (!sketch || busy) return undefined;
  if (!fqbn) { toast(t('needBoard'), true); set({ picker: true }); return undefined; }
  if (!(await saveAll())) return undefined;
  if (!(await trusted())) { toast(t('untrusted'), true); return undefined; }
  set({ busy: 'build', output: [], bottom: get().bottom === 'monitor' || get().bottom === 'plotter' ? get().bottom : 'output' });
  const r = await guard(() => call('build.compile', { sketch, fqbn, profile: profile(), clean: opts.clean, debug: opts.debug }));
  set({ busy: '' });
  if (!r || get().sketch !== sketch) return undefined; // The result belongs to a project that is no longer open.
  const diagnostics = r.diagnostics.filter((d) => d.file);
  if (opts.debug && r.ok) { set({ diagnostics }); return r; } // Debug builds are larger; do not mix their sizes in.
  set((s) => ({ diagnostics, result: r.ok ? r : s.result, previous: r.ok && s.result?.fqbn === r.fqbn ? s.result : r.ok ? undefined : s.previous }));
  say(`\n${r.ok ? t('buildOk') : t('buildFail')} · ${(r.ms / 1000).toFixed(1)} s\n`, !r.ok);
  if (!r.ok) {
    if (r.error) say(r.error + '\n', true);
    set({ bottom: diagnostics.some((d) => /error/i.test(d.severity)) ? 'problems' : 'output' });
  } else {
    set({ symbols: undefined, symbolError: undefined });
    if (!settings?.simpleMode) void call('build.symbols', { buildPath: r.buildPath, properties: r.properties })
      .then((symbols) => set({ symbols }), (e) => set({ symbolError: errorText(e) }));
  }
  return r;
}
export async function upload() {
  if (get().busy) return;
  if (get().python) return python.upload();
  const { sketch, fqbn, port, programmer } = get(); // What was on screen when the button was pressed.
  // A board that says what it is must not get the program of another family.
  const there = mismatch(get().ports.find((p) => p.address === port), fqbn);
  if (there && !(await sure(`${port}: ${there}. ${t('otherBoard')} ${get().details?.name ?? fqbn}`, t('uploadAnyway')))) return;
  const r = await build();
  if (!r?.ok) return;
  if (get().sketch !== sketch || get().fqbn !== fqbn || r.fqbn !== fqbn) { toast(t('uploadChanged'), true); return; }
  const wanted = port ? await guard(() => call('upload.fields', fqbn, port)) : [];
  const fields = wanted?.length ? await new Promise<Record<string, string> | undefined>((ok) => set({ ask: { title: `${t('upload')}: ${port}`, yes: t('upload'), fields: wanted, done: (v) => { set({ ask: undefined }); ok(v); } } })) : {};
  if (!fields || get().sketch !== sketch) return;
  set({ busy: 'upload' });
  const u = await guard(() => call('build.upload', { sketch: sketch!, fqbn, port: port || undefined, programmer: programmer || undefined, profile: profile(), fields }));
  set({ busy: '' });
  if (!u) return;
  if (u.ok) {
    if (u.port && u.port !== port) await selectPort(u.port);
    say(t('uploadOk') + '\n'); toast(t('uploadOk'));
  } else {
    say(`${t('uploadFail')}: ${u.error}\n`, true);
    if (u.missingTool) say(t('cubeHelp') + '\n', true);
    toast(u.missingTool ? t('cubeHelp') : `${t('uploadFail')}: ${errorText(u.error)}`, true);
    set({ bottom: 'output' });
  }
}
export async function afterPackagesChanged() { await loadBoards(); if (get().fqbn) await selectBoard(get().fqbn); }

// ---- start -----------------------------------------------------------------
export async function start() {
  const on = window.ide.on;
  on('engine.state', async (engine) => {
    set({ engine });
    if (engine.status !== 'ready') return;
    await loadBoards();
    if (get().sketch) { await refreshSketch(); await projectDefaults(); }
    if (get().fqbn) await selectBoard(get().fqbn);
  });
  on('ports', (ports) => set((s) => ({ ports, port: s.port || (ports.length === 1 ? ports[0].address : '') })));
  on('output', (o) => set((s) => ({ output: [...s.output, ...parts(o.text, o.error)].slice(-5000) })));
  on('progress', (p) => {
    set((s) => { const progress = { ...s.progress }; if (p.done) delete progress[p.task]; else progress[p.task] = p; return { progress }; });
  });
  on('serial.data', (d) => { if (!stream.simulated) stream.add(d); }); // Two sources in one view would garble every line.
  on('serial.state', (serial) => {
    if (get().serial.open && !serial.open && serial.reason && serial.reason !== 'closed') toast(`${t('lost')}: ${serial.path}`, true);
    set({ serial });
  });
  let refreshing: Promise<void> | undefined;
  on('open.project', (d) => void openSketch(d));
  window.addEventListener('pinmira-drop', (e) => void guard(async () => { const d = await call('fs.drop', (e as CustomEvent<string>).detail); if (d) await openSketch(d); else toast(t('dropBad'), true); }));
  on('files.changed', () => { refreshing ??= refreshSketch().finally(() => { refreshing = undefined; }); });

  const s = await call('settings.get');
  setLanguage(s.language, await call('lang.texts', s.language));
  look(s);
  set({ settings: s, engine: await call('engine.state'), ports: await call('boards.ports') });
  const now = await call('serial.now');
  set({ serial: now.state });
  if (now.recent.length && !stream.lines.length) stream.add(now.recent);
  if (get().engine.status === 'ready') await loadBoards();
  if (new URLSearchParams(location.search).has('view')) return;
  if (s.tellUpdate && Date.now() - s.lastLook > 864e5) void call('app.update').then(async (u) => { await call('settings.set', { lastLook: Date.now() }); if (u && u.version !== s.skipVersion) set({ update: u.version }); }).catch(() => {});
  const first = await call('app.startWith');
  if (first) await openSketch(first);
}
