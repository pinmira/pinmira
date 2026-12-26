import { app, BrowserWindow, clipboard, dialog, ipcMain, nativeTheme, net, screen, session, shell } from 'electron';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { Calls, Events } from '../shared/api';
import { adapt, parseExample, tooHigh } from '../shared/examples';
import { parseLesson } from '../shared/lessons';
import { nextScale, uiScale } from '../shared/scale';
import { inTurn } from '../shared/turn';
import { asciiWorkRoot, Engine, resource } from './engine';
import * as files from './files';
import { SerialService } from './serial';
import { getDrafts, getSettings, portableRoot, setDrafts, setSettings } from './settings';
import { FolderProvider, Sync } from './cloud';
import { decodeCrash } from './crash';
import { wifiVersions, wifiWrite } from './wifi';
import { git, gitCommit, gitIdentity, gitInit, gitOld, gitRisks, gitState, repoRoot } from './git';
import { mark, risks } from './trust';
import { fetchInstaller, findUpdate, repoOf } from './update';
import { symbols } from './symbols';
import { pinProject, readFlags, writeFlags } from './project';
import { bootrom } from './bootrom';
import { buildFs, planFs, run } from './fsimage';
import { readPins } from './pinfiles';
import { contentOf, say } from '../shared/lang';
import { guidePage, languages, ownFolder, setLanguage, textsOf } from './languages';
import type { CommunityPack, Firmware } from '../shared/api';
import { parseReference } from '../shared/reference';
import { attach, binToHex, collect, needsTouch, programmerProps, readBoard, readPlan, recall, remember as keepSource, runSteps, saveSource, toBin, unpack } from './readback';
import { touch } from './boardfiles';
import { openocd } from './probe';
import { DebugSession } from './debug';
import { repairOf } from './loose';
import { addPackage, packages, type PyPackage } from './mip';
import { simDebugInfo } from './dwarf';
import { CodeService } from './lsp';
import createPico from './picochip?nodeWorker';
import createChecker from './pycheck?nodeWorker';
import { firmwareFile, install as installPython, projectFiles, PyBoard } from './micropython';
import { isPython, traceback, type PyProblem } from '../shared/python';
import { pathToFileURL } from 'node:url';
import { createTest, listTests, originalFile, prepareTest } from './tests';

// Windows looks for programs in the current folder first; that must never be the folder of a project.
process.env.NoDefaultCurrentDirectoryInExePath = '1';
const portable = portableRoot();
if (process.env.PINMIRA_PROFILE) app.setPath('userData', process.env.PINMIRA_PROFILE);
else if (portable) app.setPath('userData', path.join(portable, 'settings'));
// A further window is a program of its own with its own folder, so two projects can use two ports at once.
const extra = Number(/^--window=([2-9])$/.exec(process.argv.find((a) => a.startsWith('--window=')) ?? '')?.[1]) || 0;
if (extra) {
  const main = app.getPath('userData'), mine = path.join(main, 'windows', String(extra)), read = (d: string) => { try { return JSON.parse(fs.readFileSync(path.join(d, 'settings.json'), 'utf8')); } catch { return {}; } };
  fs.mkdirSync(mine, { recursive: true });
  // The settings are those of the first window; only the place on the screen is its own.
  fs.writeFileSync(path.join(mine, 'settings.json'), JSON.stringify({ ...read(main), window: read(mine).window }));
  app.setPath('userData', mine);
}
let win: BrowserWindow | undefined;
let detached: BrowserWindow | undefined;
const engine = new Engine();
const serial = new SerialService();
let watcher: fs.FSWatcher | undefined;
let quitting = false;
let debug: DebugSession | undefined;
let pico: ReturnType<typeof createPico> | undefined; // The simulated Pico that is being debugged.
let code: CodeService | undefined;
function codeService() {
  if (!code) { code = new CodeService(resource('bin')); code.on('diagnostics', (n) => send('code.notes', n)); code.on('state', (s) => send('code.state', s)); }
  return code;
}

function send<K extends keyof Events>(name: K, payload: Events[K]) {
  if (win && !win.isDestroyed()) win.webContents.send('event', name, payload);
  // The detached monitor only follows the port; everything else belongs to the main window.
  if (/^(serial|ports|engine)/.test(name) && detached && !detached.isDestroyed()) detached.webContents.send('event', name, payload);
}
engine.on('state', (s) => send('engine.state', s));
engine.on('ports', (p) => send('ports', p));
engine.on('output', (o) => send('output', o));
engine.on('progress', (p) => send('progress', p));
serial.on('data', (d) => send('serial.data', d));
serial.on('state', (s) => send('serial.state', s));

let watched = '';
function watchFolder(dir: string) {
  if (watched === dir) return;
  watcher?.close();
  watched = dir;
  let t: NodeJS.Timeout | undefined;
  try {
    watcher = fs.watch(dir, { recursive: true }, (_e, name) => { if (name && /^\.git([\\/]|$)/.test(name)) return; clearTimeout(t); t = setTimeout(() => send('files.changed', { dir }), 200); });
    watcher.on('error', () => { watcher?.close(); watched = ''; });
  } catch { watched = ''; /* The tree can still be refreshed by hand. */ }
}
// ---- which folders and settings the window may use ----
/** Projects the user opened through a dialog, the recent list or the command line. */
const projects = new Set<string>();
const inside = (p: string, dir: string) => { const r = path.relative(dir, path.resolve(p)); return !!r && !r.startsWith('..') && !path.isAbsolute(r); };
/** Files are only changed inside opened projects, whatever the window asks for. */
function mine(p: string): string {
  if (![...projects].some((d) => inside(p, d))) throw new Error('OUTSIDE_PROJECT');
  return p;
}
/** The repository of a project, once its own settings are safe or agreed to. */
async function safeRepo(dir: string): Promise<string> {
  const root = await repoRoot(dir);
  if (!root) throw new Error('GIT_NO_REPO');
  await trustGit(root);
  return root;
}
/** Repositories the user said no to; not asked again until they press refresh. */
const refused = new Set<string>();
async function trustGit(root: string, ask = false) { const list = await gitRisks(root), id = root + mark(list); if (list.length && refused.has(id) && !ask) throw new Error('NOT_TRUSTED'); refused.delete(id); if (list.length && getSettings().trusted?.['git ' + root] !== mark(list) && !(await askGit(root, list))) throw new Error('NOT_TRUSTED'); }
async function askGit(root: string, list: string[]): Promise<boolean> {
  const r = await dialog.showMessageBox(win!, {
    type: 'warning', title: 'Pinmira', noLink: true, defaultId: 0, cancelId: 0, buttons: [say('Güvenmiyorum', 'I do not trust it'), say('Güveniyorum', 'I trust it')],
    message: say('"{0}" deposuna güveniyor musun?', 'Do you trust the repository "{0}"?', path.basename(root)),
    detail: `${say('Bu Git deposunun kendi ayarları bilgisayarında başka programlar çalıştırabilir:', 'Settings of this Git repository can start other programs on your computer:')}\n\n${list.map((x) => '• ' + x).join('\n')}`,
  });
  if (r.response !== 1) { refused.add(root + mark(list)); return false; }
  setSettings({ trusted: { ...getSettings().trusted, ['git ' + root]: mark(list) } });
  return true;
}
function syncer() { const d = getSettings().syncDir; if (!d) throw new Error('SYNC_PLACE'); return new Sync(new FolderProvider(d), path.join(app.getPath('userData'), 'sync')); }
const openRisks = (dir: string) => { const s = getSettings(), list = risks(dir, s.urls); return !list.length || s.trusted?.[path.resolve(dir)] === mark(list) ? [] : list; };
function needTrust(dir: string) { if (openRisks(dir).length) throw new Error('NOT_TRUSTED'); }
const py = new PyBoard(serial, (port) => engine.portList().find((p) => p.address === port)?.properties.vid);
let pyPackages: PyPackage[] | undefined; // The list is asked for once.
py.on('running', (on) => send('py.running', on));
py.on('done', (p) => send('py.done', p));
const firmwares = () => JSON.parse(fs.readFileSync(resource('micropython', 'boards.json'), 'utf8')) as Firmware[];
/** The syntax check has a thread of its own; a file it cannot finish does not stop the app. */
let checker: ReturnType<typeof createChecker> | undefined, checks = 0;
function checkPython(name: string, text: string): Promise<PyProblem | null> {
  const w = checker ??= createChecker({ workerData: { folder: pathToFileURL(resource('micropython')).href } }), id = ++checks;
  return new Promise((ok) => {
    const end = (p: PyProblem | null) => { clearTimeout(timer); w.off('message', read); ok(p); }, drop = () => { if (checker === w) checker = undefined; void w.terminate(); end(null); };
    const timer = setTimeout(drop, 8000), read = (m: { id?: number; error?: string; failed?: string }) => { if (m.failed) drop(); else if (m.id === id) end(m.error ? traceback(m.error, (f) => f === name) ?? null : null); };
    w.on('message', read); w.postMessage({ id, name, text });
  });
}
const agree = (dir: string) => { const list = risks(dir, getSettings().urls); setSettings({ trusted: { ...getSettings().trusted, [path.resolve(dir)]: mark(list) } }); };
/** A folder, or a file in it, given on the command line or by a double click. */
function projectFrom(args: string[], cwd: string): string | undefined {
  for (const a of args) {
    if (a.startsWith('-')) continue;
    try { const f = path.resolve(cwd, a), dir = fs.statSync(f).isDirectory() ? f : /\.(ino|pde)$/i.test(f) ? path.dirname(f) : /\.py$/i.test(f) ? path.dirname(f) : undefined; if (dir && (fs.existsSync(path.join(dir, path.basename(dir) + '.ino')) || isPython(fs.readdirSync(dir)))) return dir; } catch { /* Not a path. */ }
  }
  return undefined;
}
const readStore = () => path.join(app.getPath('userData'), 'uploads');
let startWith: string | undefined;
function samples() { const d = resource('samples'), l = contentOf(getSettings().language); return fs.readdirSync(d).filter((f) => f.endsWith('.ex')).sort().map((f) => parseExample(f.slice(0, -3), fs.readFileSync(path.join(d, f), 'utf8'), l)); }

function remember(dir: string) {
  projects.add(path.resolve(dir));
  setSettings({ recent: [dir, ...getSettings().recent.filter((x) => x !== dir)].slice(0, 12) });
  return dir;
}

/** The monitor and an uploader cannot share a port: hand it over and take it back. */
/** How this board is read and written. `now` sends it into its bootloader, where it needs that. */
async function planFor(a: { fqbn: string; port: string; sketch: string; programmer?: string }, props: Record<string, string>, now = true) {
  const usb = engine.portList().find((p) => p.address === a.port)?.properties ?? {}, tools = path.join(app.getPath('userData'), 'tools'), packages = path.join(getSettings().dataDir, 'packages');
  const lists = [props['runtime.platform.path'], props['build.core.path'] && path.resolve(props['build.core.path'], '../..')].filter(Boolean).map((d) => path.join(d, 'programmers.txt'));
  const port = now && !a.programmer && needsTouch(props, a.port) ? await touch(a.port, props['upload.wait_for_upload_port'] === 'true') : a.port;
  return readPlan(props, { port, usb: usb.vid ? `${usb.vid}:${usb.pid}` : '', debug: await engine.debugConfig({ ...a, programmer: a.programmer ?? '' }, false).catch(() => undefined), programmer: a.programmer ? programmerProps(lists, a.programmer) : undefined, openocd: () => openocd(packages, tools, (u, i) => net.fetch(u, i)) });
}
async function handOver<T extends { port?: string }>(port: string | undefined, f: () => Promise<T>): Promise<T> {
  const open = serial.current, before = open && open.path === port ? { ...open } : undefined;
  if (before) await serial.close();
  let target = before?.path ?? '';
  try { const r = await f(); target = r.port ?? target; return r; } finally {
    for (let i = 0; before && i < 20; i++) { // The board may need a moment to show up again.
      try { await serial.open({ ...before, path: target }); break; } catch { await new Promise((ok) => setTimeout(ok, 250)); }
    }
  }
}

/** All lessons are built in one folder, so its compiled core is used again; one after the other, or a build would find the code of another. */
const lessons = inTurn();
type Handlers = { [K in keyof Calls]: (...a: Parameters<Calls[K]>) => ReturnType<Calls[K]> | Promise<ReturnType<Calls[K]>> };
const calls: Handlers = {
  'app.info': () => ({ repository: repoOf(repository), version: app.getVersion(), platform: process.platform, electron: process.versions.electron, portable: !!portable }),
  'settings.get': () => getSettings(),
  'app.copy': (text) => clipboard.writeText(text),
  'lang.list': () => languages(true),
  'lang.texts': (id) => textsOf(id),
  'lang.folder': async () => { fs.mkdirSync(ownFolder(), { recursive: true }); const f = path.join(ownFolder(), 'README.txt'); if (!fs.existsSync(f)) fs.copyFileSync(resource('languages', 'README.txt'), f); shell.showItemInFolder(f); },
  'settings.set': (p) => {
    const { trusted: _t, window: _w, syncDir: _s, ...rest } = p; // Only this side decides about these.
    if (rest.recent) rest.recent = rest.recent.filter((d) => projects.has(path.resolve(d)));
    const s = setSettings(rest); setLanguage(s.language); if (p.uiScale !== undefined) if (win) fit(win); return s; },
  'settings.zoom': (way) => calls['settings.set']({ uiScale: way && win ? nextScale(win.webContents.getZoomFactor(), way) : 0 }),
  'engine.state': () => engine.state,
  'engine.restart': () => engine.restart(),
  'fs.openDialog': async () => {
    const r = await dialog.showOpenDialog(win!, { properties: ['openDirectory'], defaultPath: getSettings().userDir });
    return r.canceled ? null : remember(r.filePaths[0]);
  },
  'fs.newSketch': async () => {
    const r = await dialog.showSaveDialog(win!, { defaultPath: path.join(getSettings().userDir, say('YeniProje', 'NewProject')) });
    if (r.canceled || !r.filePath) return null;
    files.newSketch(r.filePath, getSettings().template);
    return remember(r.filePath);
  },
  'fs.newPython': async () => {
    const r = await dialog.showSaveDialog(win!, { defaultPath: path.join(getSettings().userDir, say('YeniPython', 'NewPython')) });
    if (r.canceled || !r.filePath) return null;
    files.newPython(r.filePath);
    return remember(r.filePath);
  },
  'py.check': (name, text) => checkPython(name, text),
  'py.run': (port, name, text, keep) => py.run(port, name, text, keep),
  'py.clock': (port) => py.clock(port),
  'py.packages': async () => (pyPackages ??= await packages((u, i) => net.fetch(u, i))),
  'py.addPackage': (dir, name) => { mine(path.join(dir, 'x')); return addPackage((u, i) => net.fetch(u, i), dir, name); },
  'py.stop': () => py.stop(),
  'py.restart': (port) => py.restart(port),
  'py.upload': (port, dir) => { mine(path.join(dir, 'x')); return py.upload(port, dir, (percent, text) => send('progress', { task: 'python', text, percent, done: false })).finally(() => send('progress', { task: 'python', text: '', percent: 100, done: true })); },
  'py.files': (port) => py.files(port),
  'py.get': async (port, file, dir) => {
    const to = mine(path.join(dir, file)); if (!inside(to, dir) || /[<>:"|?*\\\x00-\x1f]/.test(file)) throw new Error('OUTSIDE_PROJECT'); // The name comes from the board.
    const d = await py.get(port, file); fs.mkdirSync(path.dirname(to), { recursive: true }); fs.writeFileSync(to, d); return to;
  },
  'py.remove': (port, file) => py.remove(port, file),
  'py.boards': () => firmwares(),
  'py.install': async (id, port) => {
    const b = firmwares().find((x) => x.id === id); if (!b) throw new Error('PYTHON_NO_FILE');
    await installPython(b, { port, packages: path.join(getSettings().dataDir, 'packages'), tools: path.join(app.getPath('userData'), 'tools'), get: (u, i) => net.fetch(u, i), board: py, serial, run, log: (text, error) => send('output', { text, error }), wait: 1 });
  },
  'py.program': () => new Uint8Array(fs.readFileSync(resource('micropython', 'RPI_PICO.uf2'))),
  'py.project': (dir) => { mine(path.join(dir, 'x')); return projectFiles(dir).map((f) => ({ path: f.path, data: new Uint8Array(f.data) })); },
  'fs.tree': (dir) => { const t = files.tree(dir); watchFolder(dir); return t; },
  'fs.read': (p) => files.readText(p),
  'fs.write': (p, t, expected) => files.writeText(mine(p), t, expected),
  'fs.create': (p, dir) => {
    mine(p);
    if (fs.existsSync(p)) throw new Error('EXISTS');
    if (dir) fs.mkdirSync(p, { recursive: true });
    else { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, '', { flag: 'wx' }); }
  },
  'fs.rename': (a, b) => { mine(a); mine(b); if (fs.existsSync(b)) throw new Error('EXISTS'); fs.renameSync(a, b); },
  'fs.trash': (p) => shell.trashItem(mine(p)),
  'fs.examples': () => samples(),
  'fs.example': async (from, fqbn) => {
    const own = samples().find((x) => x.id === from); if (!own) return remember(files.copyExample(from, getSettings().userDir));
    const p = fqbn ? (await engine.boardDetails(fqbn).catch(() => undefined))?.properties : undefined, esp32 = /:esp32:/.test(fqbn ?? ''), pins = p?.['build.variant.path'] && path.join(p['build.variant.path'], 'pins_arduino.h');
    const noLed = esp32 && !!pins && fs.existsSync(pins) && !fs.readFileSync(pins, 'utf8').includes('LED_BUILTIN');
    return remember(files.writeExample(adapt(own, contentOf(getSettings().language), { high: !!fqbn && tooHigh(own, fqbn, p), noLed, led2: noLed || /:esp8266:/.test(fqbn ?? ''), fineAdc: esp32, tinyUsb: /:nrf52:/.test(fqbn ?? '') }), getSettings().userDir));
  },
  'libs.examples': (f) => engine.libraryExamples(f),
  'fs.sketchbook': () => files.sketchbook(getSettings().userDir),
  'fs.reveal': async (p) => { const own = path.join(app.getPath('documents'), 'Pinmira'), e = await shell.openPath(projects.has(path.resolve(p)) || (inside(p, own) && fs.statSync(p).isDirectory()) ? p : path.dirname(mine(p))); if (e) throw new Error(e); },
  'sketch.saveAs': async (d) => {
    const r = await dialog.showSaveDialog(win!, { defaultPath: path.join(path.dirname(d), path.basename(d) + '_2') });
    return r.canceled || !r.filePath ? null : remember(files.saveAs(d, r.filePath));
  },
  'sketch.archive': async (d) => {
    const day = new Date().toISOString().slice(0, 10), r = await dialog.showSaveDialog(win!, { defaultPath: path.join(getSettings().userDir, `${path.basename(d)}-${day}.zip`), filters: [{ name: 'ZIP', extensions: ['zip'] }] });
    if (r.canceled || !r.filePath) return null;
    await engine.archive(d, r.filePath);
    return r.filePath;
  },
  'drafts.get': (s) => getDrafts(s),
  'drafts.set': (s, texts) => setDrafts(s, texts),
  'fs.drop': (p) => { const d = projectFrom([p], '/'); return d ? remember(d) : null; },
  'fs.replace': (d, q, o, t, f) => files.replace(mine(path.join(d, 'x')) && d, q, o, t, f),
  'fs.search': (d, q, o) => files.search(d, q, o),
  'sketch.load': async (d) => ({ ...await engine.loadSketch(d), risks: openRisks(d) }),
  'sketch.trust': async (d) => {
    const list = openRisks(d);
    if (!list.length) return true;
    const lines = list.map((x) => (x.startsWith('url ') ? `• ${say('Paket adresi', 'Package address')}: ${x.slice(4)}` : `• ${x.startsWith('flag ') ? `${say('Derleyici bayrağı', 'Compiler flag')}: ${x.slice(5)}` : x}`)).join('\n');
    const r = await dialog.showMessageBox(win!, {
      type: 'warning', title: 'Pinmira', noLink: true, defaultId: 0, cancelId: 0,
      buttons: [say('Güvenmiyorum', 'I do not trust it'), say('Güveniyorum', 'I trust it')],
      message: say('"{0}" projesine güveniyor musun?', 'Do you trust the project "{0}"?', path.basename(d)),
      detail: `${say('Bu proje kendi derleme ayarlarını getiriyor. Bunlar derlerken bilgisayarında başka programlar çalıştırabilir:', 'This project brings its own build settings. They can start other programs on your computer during a build:')}\n\n${lines}\n\n${say('Projeyi yazan kişiyi tanımıyorsan güvenme. Dosyaları yine de okuyup düzenleyebilirsin, yalnız derlenmez.', 'Do not trust it if you do not know who wrote it. You can still read and edit the files; the project is just not built.')}`,
    });
    if (r.response !== 1) return false;
    agree(d);
    return true;
  },
  'sketch.pin': (a) => pinProject(mine(path.join(a.sketch, 'x')) && a.sketch, a.name, a.fqbn, a.platforms, a.libraries),
  // Flags typed in by the user are agreed to, unless something else is still open.
  'sketch.flags': (d, flags) => { const open = openRisks(d).length; writeFlags(mine(path.join(d, 'sketch.yaml')) && d, flags); if (!open) agree(d); },
  'tests.list': (s) => listTests(s),
  'tests.create': (s, n) => createTest(mine(path.join(s, 'x')) && s, n),
  'tests.build': async (s, n) => {
    needTrust(s);
    const work = prepareTest(s, n), file = path.join(s, 'tests', n, n + '.ino');
    const r = await engine.compile({ sketch: work, fqbn: 'arduino:avr:uno', flags: readFlags(s) });
    const hex = r.ok ? await calls['build.program'](r.buildPath, 'hex') as string | null : null;
    return { ok: r.ok && !!hex, error: r.error, hex: hex ?? undefined, file, diagnostics: r.diagnostics.map((d) => ({ ...d, file: originalFile(s, n, work, d.file) })) };
  },
  'pins.get': async (fqbn, sketch) => readPins((await engine.boardDetails(fqbn)).properties, sketch),
  'boards.ports': () => engine.portList(),
  'boards.all': () => engine.allBoards(),
  'boards.details': (f) => engine.boardDetails(f),
  'platforms.list': () => engine.platforms(),
  'platforms.install': (i, v) => engine.installPlatform(i, v),
  'platforms.remove': (i) => engine.removePlatform(i),
  'index.update': () => engine.updateIndex(),
  'libs.search': (q) => engine.searchLibraries(q),
  'libs.installed': () => engine.installedLibraries(),
  'libs.updates': () => engine.libraryUpdates(),
  'libs.install': (n, v, alone) => engine.installLibrary(n, v, alone),
  'libs.remove': (n) => engine.removeLibrary(n),
  'libs.installZip': async () => {
    const r = await dialog.showOpenDialog(win!, { properties: ['openFile'], filters: [{ name: 'ZIP', extensions: ['zip'] }] });
    if (r.canceled) return null;
    await engine.installZip(r.filePaths[0]);
    return path.basename(r.filePaths[0]);
  },
  'build.compile': (a) => { needTrust(a.sketch); const { flags: _f, ...rest } = a; return engine.compile(rest); }, // Flags only come from the project file.
  'upload.fields': (f, p) => engine.uploadFields(f, p),
  'build.bootloader': (a) => handOver(a.port, async () => { await engine.burnBootloader(a); return {}; }).then(() => {}),
  'build.export': (a) => files.exportProgram(a.buildPath, mine(path.join(a.sketch, 'x')) && a.sketch, a.fqbn),
  'build.cancel': () => engine.cancelBuild(),
  'build.upload': (a) => handOver(a.port, async () => {
    const dir = engine.buildPath(a.sketch, a.fqbn, a.profile), src = collect(a.sketch, a.fqbn), limit = Number((await engine.boardDetails(a.fqbn)).properties['upload.maximum_size']) || 0;
    try { keepSource(readStore(), dir, src); } catch { /* Only the memory of it is missing. */ }
    if (getSettings().attachSource) { const r = attach(dir, src, limit); if (r !== 'ok') send('output', { text: (r === 'full' ? say('Kaynak karta eklenmedi: yer yok.', 'Source not added to the board: no room.') : say('Kaynak karta eklenmedi: bu kart ailesinde desteklenmiyor.', 'Source not added to the board: not supported for this board.')) + '\n', error: false }); }
    return engine.upload(a);
  }),
  'learn.list': () => { const d = resource('lessons'), l = contentOf(getSettings().language); return fs.readdirSync(d).filter((f) => f.endsWith('.les')).sort().map((f) => parseLesson(f.slice(0, -4), fs.readFileSync(path.join(d, f), 'utf8'), l)); },
  'learn.reference': () => { const d = resource('reference'), l = contentOf(getSettings().language); return fs.existsSync(d) ? fs.readdirSync(d).filter((f) => f.endsWith('.ref')).sort().flatMap((f) => parseReference(f, fs.readFileSync(path.join(d, f), 'utf8'), l)) : []; },
  'learn.build': (code) => lessons(async () => {
    const dir = path.join(asciiWorkRoot(), 'learn', 'Lesson'); fs.mkdirSync(dir, { recursive: true }); fs.writeFileSync(path.join(dir, 'Lesson.ino'), code);
    const r = await engine.compile({ sketch: dir, fqbn: 'arduino:avr:uno', quiet: true, warnings: 'all' }), pick = (kind: RegExp) => r.diagnostics.filter((d) => kind.test(d.severity)).map((d) => ({ line: d.line, column: d.column, message: d.message, own: /Lesson\.ino$/i.test(d.file) }));
    return { hex: r.ok ? await calls['build.program'](r.buildPath, 'hex') as string : undefined, error: r.error, errors: pick(/error/i), warnings: pick(/warn/i).filter((d) => d.own) };
  }),
  'learn.project': (id, code, python) => { const name = say('Ders_', 'Lesson_') + id.replace(/[^\w]/g, '_'), dir = files.writeExample({ id, name, title: '', cat: '', boards: [], lib: '', parts: '', wiring: '', about: '', try: '', python, files: [{ name: name + '.ino', text: code }] }, getSettings().userDir); return remember(dir); },
  'platforms.community': () => { const have = new Set(getSettings().urls); return (JSON.parse(fs.readFileSync(resource('community.json'), 'utf8')) as { url: string; packs: Omit<CommunityPack, 'url'>[] }[]).filter((x) => !have.has(x.url)).flatMap((x) => x.packs.map((p) => { const r = repairOf(resource('repairs.json'), p.id); return { ...p, url: x.url, ...(r.lists ? { lists: r.lists } : {}), ...(r.c ? { c: true } : {}), ...(r.own ? { own: true } : {}) }; })); },
  'chip.read': (a) => handOver(a.port, async () => {
    const d = await engine.boardDetails(a.fqbn), day = new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 19).replace(/[T:]/g, '-');
    return { port: undefined as string | undefined, reading: await readBoard({ props: d.properties, port: a.port, plan: () => planFor(a, d.properties), store: readStore(), board: d.name, to: path.join(app.getPath('documents'), 'Pinmira', 'boards', `${a.fqbn.split(':')[2]}_${day}`), log: (text, error) => send('output', { text, error }) }) };
  }).then((r) => r.reading),
  'chip.source': (f) => { const d = toBin(f), s = unpack(d) ?? recall(readStore(), d, 0x10000); if (!s) throw new Error('READ_NO_SOURCE'); return remember(saveSource(s, getSettings().userDir)); },
  'chip.write': async (a) => {
    const props = (await engine.boardDetails(a.fqbn)).properties, plan = await planFor(a, props, false);
    const r = await dialog.showOpenDialog(win!, { properties: ['openFile'], defaultPath: path.join(app.getPath('documents'), 'Pinmira', 'boards'), filters: [{ name: plan.ext, extensions: [plan.ext] }] });
    if (r.canceled) return null;
    const work = fs.mkdtempSync(path.join(app.getPath('userData'), 'write-')), f = path.join(work, 'program.' + plan.ext);
    try {
      // The bootloader of an AVR board stays as it is; a program must not write over it.
      const limit = Number(props['upload.maximum_size']) || 0;
      if (plan.family === 'avrdude' && limit) fs.writeFileSync(f, binToHex(toBin(r.filePaths[0]).subarray(0, limit))); else fs.copyFileSync(r.filePaths[0], f);
      await handOver(a.port, async () => { await runSteps((await planFor(a, props)).write(f), (text, error) => send('output', { text, error }), work); return {}; });
    } finally { fs.rmSync(work, { recursive: true, force: true }); }
    return r.filePaths[0];
  },
  'build.data': async (a) => {
    const log = (text: string, error: boolean) => send('output', { text, error });
    const plan = planFs(a.properties, a.buildPath), image = await buildFs(a.sketch, plan, a.buildPath, log);
    if (!a.imageOnly) await handOver(a.port, async () => { const c = plan.upload(image, a.port); await run(c.exe, c.args, log); return {}; });
    return { image, size: plan.size };
  },
  'build.symbols': (r) => symbols(r.buildPath, r.properties),
  'build.program': (dir, kind) => {
    const f = fs.readdirSync(dir).find((x) => x.endsWith('.' + kind) && !x.includes('bootloader'));
    return f ? kind === 'hex' ? fs.readFileSync(path.join(dir, f), 'utf8') : new Uint8Array(fs.readFileSync(path.join(dir, f))) : null;
  },
  'sim.rom': () => bootrom(path.join(app.getPath('userData'), 'chips'), (u, i) => net.fetch(u, i)),
  'code.prepare': async (a) => { needTrust(a.sketch); return codeService().load(a.sketch, await engine.codeDatabase(a)); },
  'code.sync': (p, text) => code?.sync(p, text),
  'code.query': (m, p, params) => code?.query(m, p, params) ?? null,
  'debug.simInfo': (r) => simDebugInfo(r.buildPath, r.properties),
  'debug.start': async (a) => {
    await debug?.stop();
    const config = await engine.debugConfig(a);
    if (serial.current?.path === a.port) await serial.close();
    const d = new DebugSession();
    debug = d;
    d.on('state', (s) => { if (debug === d) send('debug.state', s); });
    d.on('log', (l) => send('debug.log', l));
    let external = a.external, end = () => {};
    try {
      if (a.simulate) {
        const uf2 = await calls['build.program'](path.dirname(config.executable), 'uf2');
        if (!uf2) throw new Error('DEBUG_UNSUPPORTED');
        const chip = createPico({ workerData: { uf2, rom: await calls['sim.rom']() } });
        pico = chip;
        end = () => { void chip.terminate(); if (pico === chip) pico = undefined; };
        d.on('state', (s) => { if (s.status === 'off') end(); });
        external = await new Promise<string>((ok, fail) => {
          chip.on('message', (m: { port?: number; serial?: Uint8Array }) => { if (m.port) ok('127.0.0.1:' + m.port); if (m.serial) send('debug.serial', m.serial); });
          chip.once('error', fail);
        });
      }
      await d.start(config, { points: a.points, changes: a.changes, external, load: !external });
    } catch (e) { end(); throw e; }
  },
  'debug.command': (c) => debug?.command(c),
  'debug.breakpoints': (p, c) => debug?.breakpoints(p, c),
  'debug.assign': (n, v, f) => { if (!debug) throw new Error('NOT_PAUSED'); return debug.assign(n, v, f); },
  'debug.memory': (w, n) => { if (!debug) throw new Error('NOT_PAUSED'); return debug.memory(w, n); },
  'debug.peripherals': () => debug?.peripherals() ?? [],
  'debug.peripheral': (n, f) => { if (!debug) throw new Error('NOT_PAUSED'); return debug.peripheral(n, f); },
  'debug.frame': (l) => debug?.frame(l) ?? [],
  'debug.evaluate': (x) => { if (!debug) throw new Error('NOT_PAUSED'); return debug.evaluate(x); },
  'debug.stop': () => debug?.stop(),
  'debug.send': (d) => pico?.postMessage({ send: d }),
  'crash.decode': (text, b) => decodeCrash(text, b.buildPath, b.properties),
  'window.detach': (view) => {
    const w = detached;
    if (w && !w.isDestroyed()) {
      const show = () => { if (!w.isDestroyed()) w.webContents.send('event', 'window.view', view === 'plotter' ? 'plotter' : 'monitor'); };
      if (w.webContents.isLoading()) w.webContents.once('did-finish-load', show); else show();
      if (w.isMinimized()) w.restore(); w.focus(); return;
    }
    detached = openWindow({ width: 900, height: 560, minWidth: 480, minHeight: 300 }, view === 'plotter' ? 'plotter' : 'monitor');
  },
  'serial.now': () => serial.now(),
  'serial.open': (o) => serial.open(o),
  'serial.close': () => serial.close(),
  'serial.write': (d) => serial.write(d),
  'serial.signals': (s) => serial.signals(s),
  'serial.log': (on) => {
    if (on) return serial.startLog(path.join(app.getPath('documents'), 'Pinmira', 'logs'), getSettings().logSplit * 1024 * 1024);
    serial.stopLog();
    return null;
  },
  'serial.share': (on) => serial.share(on),
  'serial.saveText': async (name, text) => {
    const r = await dialog.showSaveDialog(win!, { defaultPath: path.join(app.getPath('documents'), name) });
    if (r.canceled || !r.filePath) return null;
    fs.writeFileSync(r.filePath, text);
    return r.filePath;
  },
  'shell.open': async (url) => { if (/^https?:\/\//.test(url)) await shell.openExternal(url); },
  'window.new': (dir) => {
    const base = extra ? path.dirname(path.dirname(app.getPath('userData'))) : app.getPath('userData');
    // A window holds this file open for as long as it runs.
    const busy = (n: number) => { const f = path.join(base, 'windows', String(n), 'running'); if (!fs.existsSync(f)) return false; try { process.kill(Number(fs.readFileSync(f, 'utf8')), 0); return true; } catch { return false; } };
    const n = [2, 3, 4, 5, 6, 7, 8, 9].find((x) => x !== extra && !busy(x));
    if (!n) throw new Error('TOO_MANY_WINDOWS');
    spawn(process.execPath, [...(app.isPackaged ? [] : [app.getAppPath()]), `--window=${n}`, ...(dir ? [dir] : [])], { detached: true, stdio: 'ignore', env: { ...process.env, ...(process.env.PINMIRA_PROFILE ? { PINMIRA_PROFILE: base } : {}) } }).unref();
  },
  'wifi.versions': (f) => wifiVersions(path.join(app.getPath('userData'), 'tools'), (u, i) => net.fetch(u, i), f),
  'wifi.write': (a) => handOver(a.port, async () => { await wifiWrite(path.join(app.getPath('userData'), 'tools'), (u, i) => net.fetch(u, i), a, (text, error) => send('output', { text, error })); return {}; }).then(() => {}),
  'sync.choose': async () => { const r = await dialog.showOpenDialog(win!, { properties: ['openDirectory', 'createDirectory'], defaultPath: getSettings().syncDir || app.getPath('documents') }); if (r.canceled) return null; setSettings({ syncDir: r.filePaths[0] }); return r.filePaths[0]; },
  'sync.preview': (d) => syncer().preview(d),
  'sync.run': (d, choose) => { mine(path.join(d, 'x')); return syncer().run(d, choose, (f) => shell.trashItem(f)); },
  'git.state': async (d, ask) => { const root = await repoRoot(d); if (root) await trustGit(root, ask); return gitState(d); },
  'git.old': async (d, f) => gitOld(await safeRepo(d), f),
  'git.init': (d) => gitInit(mine(path.join(d, 'x')) && d),
  'git.commit': async (d, list, text) => gitCommit(await safeRepo(d), list, text),
  'git.identity': async (d, name, email) => gitIdentity(await safeRepo(d), name, email),
  'git.discard': async (d, f) => {
    const root = await safeRepo(d), file = mine(path.join(root, f.path));
    if (f.state === 'new') { await git(root, ['--literal-pathspecs', 'rm', '--cached', '--quiet', '--ignore-unmatch', '--', f.path]); await shell.trashItem(file); }
    else await git(root, ['--literal-pathspecs', 'restore', '--staged', '--worktree', '--', f.path, ...(f.from ? [f.from] : [])]);
  },
  'git.sync': async (d, way) => git(await safeRepo(d), way === 'push' ? ['push'] : ['pull', '--ff-only']),
  'app.install': async () => {
    const u = await calls['app.update']();
    if (!u?.canInstall) throw new Error('UPDATE_FAILED');
    const file = await fetchInstaller(repoOf(repository)!, u.version, app.getPath('temp'), (x, i) => net.fetch(x, i), (percent) => send('progress', { task: 'update', text: u.version, percent, done: percent >= 100 }));
    spawn(file, [], { detached: true, stdio: 'ignore' }).unref();
    app.quit();
  },
  'app.guide': async () => { const e = await shell.openPath(guidePage(getSettings().language)); if (e) throw new Error(e); },
  'app.licences': async () => { const e = await shell.openPath(app.isPackaged ? resource('THIRD_PARTY_NOTICES.txt') : path.join(app.getAppPath(), 'THIRD_PARTY_NOTICES.txt')); if (e) throw new Error(e); },
  'app.update': async () => {
    const u = await findUpdate(repoOf(repository), app.getVersion(), (x, i) => net.fetch(x, i));
    // Only the installed program can replace itself; the zip version opens the page.
    return u && { ...u, canInstall: process.platform === 'win32' && app.isPackaged && fs.existsSync(path.join(path.dirname(app.getPath('exe')), 'Uninstall Pinmira.exe')) };
  },
  'app.startWith': () => { const d = startWith; startWith = undefined; return d ? remember(d) : null; },
};
const repository = (() => { try { const r = JSON.parse(fs.readFileSync(path.join(app.getAppPath(), 'package.json'), 'utf8')).repository; return typeof r === 'string' ? r : r?.url as string | undefined; } catch { return undefined; } })();

ipcMain.handle('call', async (e, name: keyof Calls, args: unknown[]) => {
  if (![win, detached].some((w) => w && !w.isDestroyed() && e.senderFrame === w.webContents.mainFrame) || !Object.hasOwn(calls, name)) return { error: 'Not allowed' };
  try { return { value: await (calls[name] as (...a: unknown[]) => unknown)(...args) }; }
  catch (err) { return { error: err instanceof Error ? err.message : String(err) }; }
});

/** Sets the size of the interface to suit the window. */
function fit(w: BrowserWindow) {
  if (w.isDestroyed() || w.isMinimized()) return;
  if (w === detached) return; // Pages of one app share their zoom, so it follows the main window.
  const [width, height] = w.getContentSize(), factor = uiScale(width, height, getSettings().uiScale);
  if (Math.abs(w.webContents.getZoomFactor() - factor) > 0.001) w.webContents.setZoomFactor(factor);
}
let crashes: number[] = [];
function openWindow(size: Electron.BrowserWindowConstructorOptions, view?: string): BrowserWindow {
  const w = new BrowserWindow({
    ...size, show: false, backgroundColor: /light/.test(getSettings().theme) || (getSettings().theme === 'system' && !nativeTheme.shouldUseDarkColors) ? '#fffdfb' : '#17161b',
    webPreferences: { preload: path.join(import.meta.dirname, '../preload/index.cjs'), contextIsolation: true, sandbox: true, nodeIntegration: false },
  });
  w.removeMenu();
  w.on('resize', () => fit(w));
  w.webContents.on('did-finish-load', () => fit(w));
  // Tests set this, so their windows do not take the keyboard away from the person at the computer.
  w.once('ready-to-show', () => (process.env.PINMIRA_E2E ? w.showInactive() : w.show()));
  w.webContents.setWindowOpenHandler(({ url }) => { if (/^https?:\/\//.test(url)) void shell.openExternal(url); return { action: 'deny' }; });
  w.webContents.on('will-navigate', (e) => e.preventDefault());
  // A crashed page is loaded again; unsaved text comes back from the drafts.
  w.webContents.on('render-process-gone', (_e, d) => {
    if (quitting || d.reason === 'clean-exit') return;
    try { fs.appendFileSync(path.join(app.getPath('userData'), 'crash.log'), `${new Date().toISOString()} page ${view ?? 'main'}: ${d.reason} (${d.exitCode})\n`); } catch { /* The disk may be full. */ }
    crashes = [...crashes.filter((x) => Date.now() - x < 60000), Date.now()];
    if (crashes.length <= 3 && !w.isDestroyed()) w.webContents.reload();
  });
  const dev = process.env.ELECTRON_RENDERER_URL;
  if (dev) void w.loadURL(dev + (view ? `?view=${view}` : '')); else void w.loadFile(path.join(import.meta.dirname, '../renderer/index.html'), view ? { query: { view } } : {});
  return w;
}
function createWindow() {
  // Same place as last time if that is still on a screen; otherwise most of the main screen.
  const area = screen.getPrimaryDisplay().workArea, old = getSettings().window;
  const seen = old && screen.getAllDisplays().some(({ workArea: a }) => old.x < a.x + a.width - 100 && old.x + old.width > a.x + 100 && old.y >= a.y - 10 && old.y < a.y + a.height - 100);
  const small = area.width < 1400 || area.height < 820, size = { width: Math.round(area.width * 0.85), height: Math.round(area.height * 0.88) };
  const main = win = openWindow({ ...(seen ? { x: old.x, y: old.y, width: old.width, height: old.height } : size), minWidth: Math.min(900, area.width), minHeight: Math.min(560, area.height) });
  if (seen ? old.maximized : small) main.maximize();
  main.on('close', () => { if (!main.isMinimized()) try { setSettings({ window: { ...main.getNormalBounds(), maximized: main.isMaximized() } }); } catch { /* The disk may be full. */ } });
  win.on('closed', () => { if (detached && !detached.isDestroyed()) detached.close(); });
}

// Two copies would overwrite each other's settings and fight for the port; the first one takes over.
const first = app.requestSingleInstanceLock();
if (!first) app.exit();
app.on('second-instance', (_e, argv, cwd) => {
  if (!win || win.isDestroyed()) return;
  if (win.isMinimized()) win.restore();
  win.focus();
  const d = projectFrom(argv.slice(1), cwd);
  if (d) send('open.project', remember(d));
});

if (first) void app.whenReady().then(() => {
  if (extra) fs.writeFileSync(path.join(app.getPath('userData'), 'running'), String(process.pid));
  files.setLocale(app.getSystemLocale());
  for (const d of getSettings().recent) projects.add(path.resolve(d));
  startWith = projectFrom(process.argv.slice(app.isPackaged ? 1 : 2), process.cwd());
  // Copy and paste only; camera, location and the rest stay closed.
  const allowed = new Set(['clipboard-sanitized-write', 'clipboard-read']);
  session.defaultSession.setPermissionRequestHandler((_w, p, cb) => cb(allowed.has(p)));
  session.defaultSession.setPermissionCheckHandler((_w, p) => allowed.has(p));
  createWindow();
  engine.start().catch(() => {}); // The failure is shown through the engine state.
});
app.on('window-all-closed', () => app.quit());
app.on('before-quit', (e) => {
  if (quitting) return;
  e.preventDefault(); quitting = true;
  watcher?.close();
  void checker?.terminate();
  // The debugger lets go of the simulated chip first, and what the port still held goes into the log.
  const chip = Promise.resolve(debug?.stop()).finally(() => pico?.terminate()), port = Promise.allSettled([serial.close(), serial.share(false)]).then(() => serial.stopLog());
  // Closing must always work, whatever hangs.
  void Promise.race([Promise.allSettled([chip, code?.stop(), port, engine.stop()]), new Promise((ok) => setTimeout(ok, 8000))]).then(() => { setTimeout(() => app.exit(), 3000); app.quit(); });
});
