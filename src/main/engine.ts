// Talks to the arduino-cli daemon over gRPC. One long-lived instance serves browsing and
// normal builds; builds with a sketch profile get their own instance, because a profile
// replaces the set of installed platforms and libraries.
import { engineFlags } from './trust';
import { app, net, session } from 'electron';
import { spawn, type ChildProcess } from 'node:child_process';
import crypto from 'node:crypto';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import * as grpc from '@grpc/grpc-js';
import * as protoLoader from '@grpc/proto-loader';
import type {
  BoardDetails, BoardItem, CompileArgs, CompileResult, EngineState, LibraryItem, PlatformItem, PortInfo,
  Diagnostic, Progress, SketchInfo, UploadArgs, UploadResult,
} from '../shared/api';
import type { DebugConfig } from './debug';
import { borrowed, installLoose, installLooseTool, LOOSE, looseTool, mendFiles, mirrorsOf, repairOf, sumsOf, toolless, upToDate } from './loose';
import { BROKEN, fromMirrors, GONE } from './mirror';
import { decodeOpenOcd } from './openocd';
import { download, onDisk } from './indexes';
import { checkProjectFile, readFlags } from './project';
import { getSettings } from './settings';
import { measure } from './size';
import { findSvd } from './svd';

type Any = any; // gRPC messages are loaded at run time and have no static types.
const isAscii = (s: string) => /^[\x20-\x7e]*$/.test(s);

export function resource(...parts: string[]): string {
  return path.join(app.isPackaged ? process.resourcesPath : path.join(app.getAppPath(), 'resources'), ...parts);
}

/** Some linkers fail when the output folder has non-ASCII characters, so pick a plain one. */
export function asciiWorkRoot(): string {
  const candidates = [
    process.env.PINMIRA_WORK, path.join(app.getPath('userData'), 'work'), path.join(os.tmpdir(), 'pinmira'),
    path.join(process.env.ProgramData ?? 'C:\\ProgramData', 'pinmira'),
  ].filter((x): x is string => !!x);
  const root = candidates.find(isAscii) ?? candidates[0];
  fs.mkdirSync(root, { recursive: true });
  return root;
}

const props = (list: string[]) =>
  Object.fromEntries(list.map((l) => { const i = l.indexOf('='); return [l.slice(0, i), l.slice(i + 1)]; }));

const cleanError = (e: Any): string => (e?.details || e?.message || String(e)).trim();

const STALE = 'INSTANCE_STALE';
/** Headers whose usual library has another name. */
const KNOWN: Record<string, string> = { 'DHT.h': 'DHT sensor library', 'LiquidCrystal_I2C.h': 'LiquidCrystal I2C', 'IRremote.hpp': 'IRremote', 'MFRC522.h': 'MFRC522', 'HX711.h': 'HX711', 'BH1750.h': 'BH1750', 'TinyGPS++.h': 'TinyGPSPlus', 'ESP32Servo.h': 'ESP32Servo', 'Adafruit_Sensor.h': 'Adafruit Unified Sensor' };
export class Engine extends EventEmitter {
  state: EngineState = { status: 'stopped' };
  private proc?: ChildProcess;
  private client?: Any;
  private instance?: Any;
  private watch?: Any;
  private ports = new Map<string, PortInfo>();
  private queue: Promise<unknown> = Promise.resolve();
  private build?: Any;
  private restarts: number[] = [];
  private stopping = false;
  private openocd?: { decode(b: Uint8Array): unknown };

  private setState(s: EngineState) { this.state = s; this.emit('state', s); }
  private progress(p: Progress) { this.emit('progress', p); }

  async start(): Promise<void> {
    this.stopping = false;
    this.openocd = { decode: decodeOpenOcd };
    this.setState({ status: 'starting' });
    try {
      const port = await this.spawnDaemon();
      const def = protoLoader.loadSync('cc/arduino/cli/commands/v1/commands.proto', {
        includeDirs: [resource('proto')], keepCase: true, longs: Number, enums: String, defaults: true, oneofs: true,
      });
      const pkg = (grpc.loadPackageDefinition(def) as Any).cc.arduino.cli.commands.v1;
      // The library index is larger than the 4 MB default limit.
      const big = { 'grpc.max_receive_message_length': 512 * 1024 * 1024, 'grpc.max_send_message_length': 64 * 1024 * 1024 };
      this.client = new pkg.ArduinoCoreService(`127.0.0.1:${port}`, grpc.credentials.createInsecure(), big);
      const { version } = await this.unary('Version');
      this.instance = (await this.unary('Create')).instance;
      const warnings = await this.init(this.instance);
      this.progress({ task: 'init', text: '', percent: 100, done: true });
      this.setState({ status: 'ready', version, message: warnings.join('\n') || undefined });
      this.watchPorts();
      void this.completeIndexes(warnings).then(() => this.refreshLists());
    } catch (e) {
      this.setState({ status: 'failed', message: cleanError(e) });
      throw e;
    }
  }

  async stop(): Promise<void> {
    this.stopping = true;
    this.watch?.cancel();
    this.client?.close();
    const p = this.proc;
    this.proc = undefined;
    if (!p || p.exitCode !== null || p.signalCode !== null) return;
    await new Promise<void>((done) => {
      const t = setTimeout(() => p.kill(), 3000);
      p.once('exit', () => { clearTimeout(t); done(); });
      p.stdin?.end(); // The daemon stops by itself when its input closes.
    });
  }

  async restart() { await this.stop(); this.ports.clear(); this.emit('ports', []); await this.start(); }

  private async systemProxy(): Promise<string> {
    const m = /^(PROXY|HTTPS|SOCKS5?) ([\w.:[\]-]+)/.exec(await session.defaultSession.resolveProxy('https://downloads.arduino.cc/').catch(() => ''));
    return m ? `${{ PROXY: 'http', HTTPS: 'https' }[m[1]] ?? 'socks5'}://${m[2]}` : '';
  }
  private async spawnDaemon(): Promise<number> {
    const s = getSettings(), proxy = await this.systemProxy();
    for (const d of [s.dataDir, path.join(s.userDir, 'libraries')]) fs.mkdirSync(d, { recursive: true });
    const cfg = path.join(app.getPath('userData'), 'engine.json');
    fs.mkdirSync(path.dirname(cfg), { recursive: true });
    fs.writeFileSync(cfg, JSON.stringify({
      directories: { data: s.dataDir, downloads: path.join(s.dataDir, 'staging'), user: s.userDir },
      board_manager: { additional_urls: onDisk(s.dataDir, s.urls) },
      // Company networks: use the same proxy as the rest of the computer.
      network: { connection_timeout: '600s', ...(proxy ? { proxy } : {}) },
      locale: s.language,
    }));
    const exe = process.env.PINMIRA_CLI ?? resource('bin', process.platform === 'win32' ? 'arduino-cli.exe' : 'arduino-cli');
    return new Promise((ok, fail) => {
      const p = spawn(exe, ['daemon', '--port', '0', '--json', '--config-file', cfg], {
        stdio: ['pipe', 'pipe', 'pipe'], windowsHide: true, env: { ...process.env, NO_COLOR: '1' },
      });
      this.proc = p;
      let out = '', err = '', settled = false;
      const t = setTimeout(() => { p.kill(); fail(new Error('Engine start timed out. ' + err)); }, 120000); // A virus scanner can hold a new program for long.
      p.stderr!.on('data', (d) => { err = (err + d).slice(-4000); });
      p.stdout!.on('data', (d) => {
        if (settled) return;
        out += d;
        const m = /"Port"\s*:\s*"(\d+)"/.exec(out);
        if (m) { settled = true; clearTimeout(t); ok(Number(m[1])); }
      });
      p.once('error', (e) => { clearTimeout(t); fail(e); });
      p.once('exit', (code) => {
        clearTimeout(t);
        if (!settled) { settled = true; fail(new Error(`Engine exited (${code}). ${err}`)); return; }
        if (this.proc !== p || this.stopping) return;
        // Unexpected exit: restart, but give up after three crashes in one minute.
        this.setState({ status: 'stopped', message: `Engine exited (${code}). ${err}` });
        const now = Date.now();
        this.restarts = [...this.restarts.filter((x) => now - x < 60000), now];
        this.ports.clear(); this.emit('ports', []);
        if (this.restarts.length <= 3) setTimeout(() => this.start().catch(() => {}), 500);
        else this.setState({ status: 'failed', message: `Engine keeps stopping. ${err}` });
      });
    });
  }

  private unary(name: string, req: Any = {}): Promise<Any> {
    if (!this.client) return Promise.reject(new Error('Engine is not running'));
    return new Promise((ok, fail) => this.client[name](req, (e: Any, r: Any) => (e ? fail(new Error(cleanError(e))) : ok(r))));
  }

  /** Runs a streaming call; resolves on end, rejects on a gRPC error. */
  private stream(name: string, req: Any, each: (m: Any) => void, keep?: (call: Any) => void): Promise<void> {
    if (!this.client) return Promise.reject(new Error('Engine is not running'));
    return new Promise((ok, fail) => {
      const call = this.client[name](req);
      keep?.(call);
      call.on('data', each);
      call.on('error', (e: Any) => fail(new Error(e.metadata?.get('grpc-status-details-bin').some((d: Buffer | string) => String(d).includes('InstanceNeedsReinitialization')) ? STALE : cleanError(e))));
      call.on('end', () => ok());
    });
  }

  /** Install, build and re-index steps must not overlap on one instance. */
  private exclusive<T>(f: () => Promise<T>): Promise<T> {
    const run = this.queue.then(f, f);
    this.queue = run.catch(() => {});
    return run;
  }

  private async init(instance: Any, extra: Any = {}): Promise<string[]> {
    const errors: string[] = [];
    const show = this.tasks('init');
    await this.stream('Init', { instance, ...extra }, (m) => {
      if (m.message === 'error') errors.push(m.error.message);
      if (m.message === 'init_progress') show(m.init_progress);
    });
    return errors;
  }

  private tasks(task: string) {
    let label = '', total = 0, last = 0;
    return (m: Any) => {
      const d = m.progress ?? m.download_progress, t = m.task_progress;
      if (d?.start) { label = d.start.label || d.start.url; total = 0; this.progress({ task, text: label, percent: 0, done: false }); }
      if (d?.update) {
        total = d.update.total_size || total;
        if (Date.now() - last > 100) { last = Date.now(); this.progress({ task, text: label, percent: total ? (100 * d.update.downloaded) / total : 0, done: false }); }
      }
      if (d?.end && !d.end.success) this.emit('output', { text: d.end.message + '\n', error: true });
      if (t && (t.name || t.message)) this.progress({ task, text: t.message || t.name, percent: t.percent || 0, done: false });
    };
  }

  private async withProgress<T>(task: string, f: () => Promise<T>): Promise<T> {
    try {
      const r = await f();
      this.progress({ task: 'init', text: '', percent: 100, done: true });
      this.progress({ task, text: '', percent: 100, done: true });
      return r;
    } catch (e) {
      this.progress({ task, text: cleanError(e), percent: 0, done: true, failed: true });
      throw e;
    }
  }

  // ---- ports -------------------------------------------------------------
  private watchPorts() {
    const call = this.client.BoardListWatch({ instance: this.instance, skip_cloud_api_for_board_detection: true });
    this.watch = call;
    let retried = false;
    const again = () => {
      if (retried || this.watch !== call || this.stopping || this.state.status !== 'ready') return;
      retried = true;
      setTimeout(() => { if (this.watch === call && !this.stopping && this.state.status === 'ready') this.watchPorts(); }, 2000);
    };
    call.on('data', (m: Any) => {
      if (!m.port?.port) return;
      const p = m.port.port, key = p.protocol + '|' + p.address;
      if (m.event_type === 'remove') this.ports.delete(key);
      else this.ports.set(key, {
        address: p.address, label: p.label || p.address, protocol: p.protocol, protocolLabel: p.protocol_label,
        hardwareId: p.hardware_id, properties: p.properties ?? {},
        boards: (m.port.matching_boards ?? []).map((b: Any) => ({ name: b.name, fqbn: b.fqbn })),
      });
      this.emit('ports', this.portList());
    });
    call.on('error', again);
    call.on('end', again);
  }
  portList(): PortInfo[] {
    return [...this.ports.values()].sort((a, b) => a.address.localeCompare(b.address, 'en', { numeric: true }));
  }

  // ---- boards and platforms ----------------------------------------------
  async allBoards(): Promise<BoardItem[]> {
    const r = await this.unary('BoardListAll', { instance: this.instance });
    // Boards whose files the maker has left out of the package cannot be built.
    const gone = (f: string) => (repairOf(resource('repairs.json'), f.split(':').slice(0, 2).join(':')).hide ?? []).includes(f.split(':')[2]);
    return r.boards.filter((b: Any) => !gone(b.fqbn)).map((b: Any) => ({ name: b.name, fqbn: b.fqbn, platform: b.platform?.release?.name || b.platform?.metadata?.id || '' }));
  }
  async boardDetails(fqbn: string, instance: Any = this.instance): Promise<BoardDetails> {
    const r = await this.unary('BoardDetails', { instance, fqbn });
    return {
      name: r.name, fqbn: r.fqbn, version: r.version, properties: props(r.build_properties),
      options: r.config_options.map((o: Any) => ({ option: o.option, label: o.option_label, values: o.values.map((v: Any) => ({ value: v.value, label: v.value_label, selected: v.selected })) })),
      programmers: r.programmers.map((p: Any) => ({ id: p.id, name: p.name })),
    };
  }
  async platforms(): Promise<PlatformItem[]> {
    const r = await this.unary('PlatformSearch', { instance: this.instance, search_args: '', manually_installed: true });
    // Packages whose files cannot be had any more are not offered; one that is installed stays in the list.
    return r.search_output.filter((p: Any) => p.installed_version || !repairOf(resource('repairs.json'), p.metadata.id).gone).map((p: Any): PlatformItem => {
      const rel = p.releases[p.installed_version] ?? p.releases[p.latest_version] ?? Object.values(p.releases)[0] ?? {};
      return {
        id: p.metadata.id, name: rel.name || p.metadata.id, maintainer: p.metadata.maintainer, installed: p.installed_version,
        latest: p.latest_version, deprecated: p.metadata.deprecated || !!rel.deprecated,
        versions: Object.keys(p.releases).sort((a, b) => b.localeCompare(a, 'en', { numeric: true })),
        boards: (rel.boards ?? []).map((b: Any) => b.name),
      };
    });
  }
  installPlatform(id: string, version: string) {
    const [platform_package, architecture] = id.split(':');
    const task = 'platform:' + id;
    return this.exclusive(() => this.withProgress(task, async () => {
      const install = () => this.stream('PlatformInstall', { instance: this.instance, platform_package, architecture, version, skip_post_install: !!process.env.PINMIRA_NO_DRIVERS }, this.tasks(task));
      // Every fault that can be mended is mended once, then the engine tries again.
      const get = (u: string, i: { signal: AbortSignal }) => net.fetch(u, i), dir = getSettings().dataDir, mended = new Set<string>(); let again = 0;
      for (;;) {
        try { await install(); break; } catch (e) {
          const m = cleanError(e); if (BROKEN.test(m) && again++ < 8) { await new Promise((r) => setTimeout(r, 2000)); continue; }
          const tool = looseTool(m), key = tool?.join(':') ?? (GONE.test(m) ? 'gone' : LOOSE.test(m) ? 'loose' : ''); if (!key || mended.has(key)) throw e; mended.add(key);
          if (tool) { await installLooseTool(dir, tool, get); await this.init(this.instance); /* The engine looks for installed tools only when it starts. */ } else if (key === 'gone') { if (!(await fromMirrors(dir, id, mirrorsOf(resource('repairs.json')), get))) throw e; } else { await installLoose(dir, platform_package, architecture, version, get); break; }
        }
      }
      const home = path.join(dir, 'packages', platform_package, 'hardware', architecture), boards = () => (fs.existsSync(home) ? fs.readdirSync(home).map((v) => path.join(home, v, 'boards.txt')).filter((f) => fs.existsSync(f)) : []);
      // The engine says it is done, but of some loose archives it has unpacked nothing.
      if (!boards().length) await installLoose(dir, platform_package, architecture, version, get);
      for (const f of boards()) mendFiles(path.dirname(f), repairOf(resource('repairs.json'), id).patch);
      // Tools the package uses without saying so.
      const text = boards().map((f) => fs.readFileSync(f, 'utf8')).join('\n');
      const wanted = [...(repairOf(resource('repairs.json'), id).needs ?? []), ...(toolless(dir, id) ? ['arduino:avr'] : [])], needs = [...new Set([...wanted, ...borrowed(text, id)])], have = needs.length ? await this.platforms() : [];
      for (const n of needs.filter((x) => { const p = have.find((y) => y.id === x); return p ? !p.installed : wanted.includes(x); })) { const [v, arch] = n.split(':'); await this.stream('PlatformInstall', { instance: this.instance, platform_package: v, architecture: arch, version: '', skip_post_install: !!process.env.PINMIRA_NO_DRIVERS }, this.tasks(task)); }
      await this.init(this.instance);
    }));
  }
  removePlatform(id: string) {
    const [platform_package, architecture] = id.split(':');
    const task = 'platform:' + id;
    return this.exclusive(() => this.withProgress(task, async () => {
      await this.stream('PlatformUninstall', { instance: this.instance, platform_package, architecture }, this.tasks(task));
      await this.init(this.instance);
    }));
  }
  /** Gives the engine every list that is on disk and reloads it. */
  private async useIndexes(): Promise<string[]> {
    const s = getSettings();
    await this.unary('SettingsSetValue', { key: 'board_manager.additional_urls', encoded_value: JSON.stringify(onDisk(s.dataDir, s.urls)), value_format: 'json' });
    return this.init(this.instance);
  }
  /** Downloads lists that are missing after the start, without holding anything up. */
  private async completeIndexes(warnings: string[]) {
    const s = getSettings(), have = new Set(onDisk(s.dataDir, s.urls)), client = this.client;
    const missing = s.urls.filter((u) => u.trim() && !have.has(u));
    if (!missing.length) return;
    const r = await download(s.dataDir, missing, (u, i) => net.fetch(u, i), undefined, sumsOf(resource('repairs.json')));
    if (this.client !== client || this.stopping) return;
    const notes = r.saved.length ? await this.exclusive(() => this.useIndexes()).catch((e) => [cleanError(e)]) : warnings;
    this.progress({ task: 'init', text: '', percent: 100, done: true });
    if (this.state.status === 'ready') this.setState({ ...this.state, message: [...r.failed.map((u) => 'INDEX_UNREACHABLE ' + u), ...notes].join('\n') || undefined });
  }
  updateIndex(): Promise<string[]> {
    return this.exclusive(() => this.withProgress('index', async () => {
      const problems: string[] = [];
      const show = this.tasks('index');
      // One unreachable package address must not block the others.
      const s = getSettings(), own = download(s.dataDir, s.urls, (u, i) => net.fetch(u, i), undefined, sumsOf(resource('repairs.json')));
      for (const rpc of ['UpdateIndex', 'UpdateLibrariesIndex'])
        await this.stream(rpc, { instance: this.instance, ...(rpc === 'UpdateIndex' ? { ignore_custom_package_indexes: true } : {}) }, show).catch((e) => problems.push(cleanError(e)));
      problems.push(...(await own).failed.map((u) => 'INDEX_UNREACHABLE ' + u), ...await this.useIndexes());
      return problems;
    }));
  }

  // ---- libraries ---------------------------------------------------------
  private libItem(name: string, r: Any, extra: Partial<LibraryItem>): LibraryItem {
    return {
      name, author: r?.author ?? '', sentence: r?.sentence ?? '', website: r?.website ?? '', category: r?.category ?? '',
      license: r?.license ?? '', architectures: r?.architectures ?? [], installed: '', latest: r?.version ?? '', versions: [], examples: [], includes: r?.provides_includes ?? [], ...extra,
    };
  }
  async searchLibraries(query: string): Promise<LibraryItem[]> {
    const header = /^provides=(\S+)$/.exec(query)?.[1];
    // Many libraries do not say in the index which files they bring, so their names are searched as well.
    if (header) { const stem = header.replace(/\.\w+$/, ''), lists = [await this.find(KNOWN[header] ?? stem.replace(/_/g, ' ')), await this.find(query)], seen = new Set<string>(); return lists.flat().filter((l) => !seen.has(l.name) && seen.add(l.name)).slice(0, 200); }
    return this.find(query);
  }
  private async find(query: string): Promise<LibraryItem[]> {
    const [r, have] = await Promise.all([
      this.unary('LibrarySearch', { instance: this.instance, search_args: query, omit_releases_details: true }),
      this.installedLibraries(),
    ]);
    const map = new Map(have.map((l) => [l.name, l]));
    const q = query.trim().toLowerCase();
    const score = (n: string) => (n.toLowerCase() === q ? 0 : n.toLowerCase().startsWith(q) ? 1 : n.toLowerCase().includes(q) ? 2 : 3);
    return r.libraries
      .map((l: Any) => this.libItem(l.name, l.latest, {
        installed: map.get(l.name)?.installed ?? '', examples: map.get(l.name)?.examples ?? [],
        versions: [...l.available_versions].reverse(),
      }))
      .sort((a: LibraryItem, b: LibraryItem) => score(a.name) - score(b.name) || a.name.localeCompare(b.name))
      .slice(0, 200);
  }
  async installedLibraries(): Promise<LibraryItem[]> {
    const r = await this.unary('LibraryList', { instance: this.instance, all: true });
    return r.installed_libraries
      .filter((x: Any) => x.library.location === 'LIBRARY_LOCATION_USER')
      .map((x: Any) => this.libItem(x.library.name, x.library, { installed: x.library.version || '?', examples: x.library.examples }));
  }
  async libraryExamples(fqbn: string): Promise<{ name: string; board: boolean; examples: string[] }[]> {
    const r = await this.unary('LibraryList', { instance: this.instance, all: true, fqbn });
    return r.installed_libraries.filter((x: Any) => x.library.examples.length).map((x: Any) => ({ name: x.library.name, board: x.library.location !== 'LIBRARY_LOCATION_USER', examples: x.library.examples })).sort((a: Any, b: Any) => a.name.localeCompare(b.name));
  }
  archive(sketch_path: string, archive_path: string): Promise<void> { return this.unary('ArchiveSketch', { sketch_path, archive_path, include_build_dir: false, overwrite: true }); }
  /** New boards and libraries appear by themselves: lists older than a day are loaded again, without holding anything up. */
  private async refreshLists() {
    const f = path.join(getSettings().dataDir, 'library_index.json');
    let age = 0; try { age = Date.now() - fs.statSync(f).mtimeMs; } catch { return; }
    if (age < 24 * 3600 * 1000 || process.env.PINMIRA_E2E) return;
    const s = getSettings(), client = this.client, quiet = () => {};
    // Downloading happens beside everything else; only the short reload has to wait for a running build.
    await Promise.allSettled([download(s.dataDir, s.urls, (u, i) => net.fetch(u, i), undefined, sumsOf(resource('repairs.json'))), this.stream('UpdateIndex', { instance: this.instance, ignore_custom_package_indexes: true }, quiet), this.stream('UpdateLibrariesIndex', { instance: this.instance }, quiet)]);
    if (this.client !== client || this.stopping) return;
    await this.exclusive(() => this.useIndexes()).catch(() => {});
    this.progress({ task: 'init', text: '', percent: 100, done: true });
  }
  async libraryUpdates(): Promise<{ name: string; installed: string; latest: string }[]> {
    const r = await this.unary('LibraryList', { instance: this.instance, updatable: true });
    return r.installed_libraries.filter((x: Any) => x.library.location === 'LIBRARY_LOCATION_USER' && x.release?.version && x.library.version).map((x: Any) => ({ name: x.library.name, installed: x.library.version, latest: x.release.version }));
  }
  private libraryTask(task: string, rpc: string, req: Any) {
    return this.exclusive(() => this.withProgress(task, async () => {
      await this.stream(rpc, { instance: this.instance, ...req }, this.tasks(task));
      await this.init(this.instance);
    }));
  }
  installLibrary(name: string, version: string, alone = false) { return this.libraryTask('lib:' + name, 'LibraryInstall', { name, version, no_deps: alone }); }
  removeLibrary(name: string) { return this.libraryTask('lib:' + name, 'LibraryUninstall', { name }); }
  installZip(file: string) { return this.libraryTask('lib:zip', 'ZipLibraryInstall', { path: file, overwrite: true }); }

  // ---- sketches and profiles ---------------------------------------------
  async loadSketch(dir: string): Promise<SketchInfo> {
    checkProjectFile(dir); // A malformed file can crash the engine.
    const { sketch: s } = await this.unary('LoadSketch', { sketch_path: dir });
    return {
      mainFile: s.main_file, defaultFqbn: s.default_fqbn, defaultPort: s.default_port, defaultProfile: s.default_profile?.name ?? '', flags: readFlags(dir), risks: [],
      profiles: s.profiles.map((p: Any) => ({
        name: p.name, fqbn: p.fqbn, platforms: p.platforms.map((x: Any) => `${x.id} ${x.version ?? ''}`.trim()),
        libraries: p.libraries.map((x: Any) => x.index_library ? `${x.index_library.name} ${x.index_library.version}` : x.local_library?.path ?? ''),
      })),
    };
  }

  // ---- build and upload --------------------------------------------------
  buildPath(sketch: string, fqbn: string, profile = '', debug = false): string {
    const h = crypto.createHash('sha1').update([path.resolve(sketch).toLowerCase(), fqbn, profile, debug].join('|')).digest('hex').slice(0, 16);
    const dir = path.join(asciiWorkRoot(), 'build', h);
    fs.mkdirSync(dir, { recursive: true });
    return dir;
  }
  private async onInstance<T>(sketch: string, profile: string | undefined, f: (instance: Any) => Promise<T>): Promise<T> {
    if (!profile) {
      try { return await f(this.instance); } catch (e) {
        // Another program, such as Arduino IDE, changed the packages in the shared folder: load them again.
        if (!(e instanceof Error) || e.message !== STALE) throw e;
        await this.init(this.instance);
        this.progress({ task: 'init', text: '', percent: 100, done: true });
        return f(this.instance);
      }
    }
    const { instance } = await this.unary('Create');
    try {
      const errors = await this.init(instance, { profile, sketch_path: sketch });
      if (errors.length) throw new Error(errors.join('\n'));
      return await f(instance);
    } finally { this.progress({ task: 'init', text: '', percent: 100, done: true }); await this.unary('Destroy', { instance }).catch(() => {}); }
  }
  /** The board a build is for: a profile names its own, whatever is selected. */
  private async boardOf(a: { sketch: string; fqbn: string; profile?: string }): Promise<string> { return a.profile ? (await this.loadSketch(a.sketch)).profiles.find((p) => p.name === a.profile)?.fqbn || a.fqbn : a.fqbn; }
  compile(a: CompileArgs): Promise<CompileResult> {
    this.indexing?.cancel();
    return this.exclusive(async () => {
      const t0 = Date.now(), s = getSettings(), buildPath = this.buildPath(a.sketch, a.fqbn, a.profile, a.debug);
      const res: CompileResult = { ok: false, ms: 0, buildPath, fqbn: a.fqbn, profile: a.profile, sections: [], diagnostics: [], libraries: [], platforms: [], properties: {} };
      try {
        checkProjectFile(a.sketch);
        const board = await this.boardOf(a);
        await this.onInstance(a.sketch, a.profile, async (instance) => { const tuned = a.debug ? await this.debugTuning(board, instance) : { fqbn: a.profile ? '' : board, build_properties: [] }; return this.stream('Compile', {
          instance, fqbn: tuned.fqbn, build_properties: await this.withFlags(instance, board, a.flags ?? readFlags(a.sketch), tuned.build_properties), sketch_path: a.sketch, build_path: buildPath, warnings: a.warnings ?? s.warnings, verbose: s.verbose,
          optimize_for_debug: !!a.debug, clean: !!a.clean,
        }, (m) => {
          if (m.message === 'out_stream') { if (!a.quiet) this.emit('output', { text: m.out_stream.toString('utf8'), error: false }); }
          else if (m.message === 'err_stream') { if (!a.quiet) this.emit('output', { text: m.err_stream.toString('utf8'), error: true }); }
          else if (m.message === 'progress') this.progress({ task: 'build', text: m.progress.name || m.progress.message, percent: m.progress.percent, done: false });
          else if (m.message === 'result') {
            const r = m.result;
            res.sections = r.executable_sections_size.map((x: Any) => ({ name: x.name, size: x.size, max: x.max_size }));
            res.diagnostics = r.diagnostics.map((d: Any) => ({ severity: /fatal/i.test(d.severity) ? 'ERROR' : d.severity, message: d.message, file: d.file, line: d.line, column: d.column }));
            res.libraries = r.used_libraries.map((l: Any) => ({ name: l.name, version: l.version, location: l.location, dir: l.install_dir }));
            res.properties = props(r.build_properties);
            const seen = new Set<string>();
            for (const p of [r.board_platform, r.build_platform]) if (p?.id && !seen.has(p.id)) { seen.add(p.id); res.platforms.push({ id: p.id, version: p.version, url: p.package_url }); }
          }
        }, (call) => { this.build = call; }); });
        res.ok = true;
      } catch (e) { res.error = cleanError(e); }
      this.build = undefined;
      if (!res.sections.length) res.sections = await measure(buildPath, res.properties);
      res.diagnostics = this.keepWarnings(buildPath, res, !!a.clean);
      res.ms = Date.now() - t0;
      this.progress({ task: 'build', text: res.error ?? '', percent: 100, done: true, failed: !res.ok });
      return res;
    });
  }
  /** The engine answers OK even when the program was never built, so check that first. */
  async debugConfig(a: { sketch: string; fqbn: string; profile?: string; port?: string; programmer?: string }, needProgram = true): Promise<DebugConfig> {
    const import_dir = this.buildPath(a.sketch, a.fqbn, a.profile, true), fqbn = await this.boardOf(a), port = this.portList().find((p) => p.address === a.port);
    const req = { fqbn, sketch_path: a.sketch, import_dir, programmer: a.programmer ?? '', interpreter: 'mi3', port: port && { address: port.address, protocol: port.protocol, properties: port.properties } };
    const { r, props } = await this.onInstance(a.sketch, a.profile, async (instance): Promise<{ r: Any; props: Record<string, string> }> => {
      let r: Any;
      try { r = await this.unary('GetDebugConfig', { instance, ...req }); } catch (e) { if (e instanceof Error && e.message === STALE) throw e; throw new Error(/not supported|unsupported/i.test(cleanError(e)) ? 'DEBUG_UNSUPPORTED' : cleanError(e)); }
      return { r, props: needProgram ? (await this.boardDetails(fqbn, instance)).properties : {} };
    });
    if (needProgram && !fs.existsSync(r.executable)) throw new Error('Program file not found: ' + r.executable);
    const o = r.server_configuration?.value ? this.openocd!.decode(r.server_configuration.value) as Any : {};
    return { executable: r.executable, toolchainPath: r.toolchain_path, prefix: r.toolchain_prefix, serverPath: r.server_path || o.path || '', scriptsDir: o.scripts_dir ?? '', scripts: o.scripts ?? [], svd: findSvd(r.svd_file, props['runtime.platform.path'], props['build.chip'] || props['build.mcu']) ?? '' };
  }
  /** Boards without their own debug flags would be built for size, which hides variables. */
  private async debugTuning(fqbn: string, instance: Any): Promise<{ fqbn: string; build_properties: string[] }> {
    const d = await this.boardDetails(fqbn, instance), arch = fqbn.split(':')[1];
    if (d.properties['compiler.optimization_flags.debug']) return { fqbn, build_properties: [] };
    if (arch === 'avr' || arch === 'megaavr') return { fqbn, build_properties: ['c', 'cpp'].map((x) => `compiler.${x}.extra_flags=${d.properties[`compiler.${x}.extra_flags`] ?? ''} -Og -fno-lto`) };
    for (const o of d.options) {
      const v = o.values.find((x) => /-Og\b/.test(x.label)) ?? (/optimi[sz]e|^opt/i.test(o.option + o.label) ? o.values.find((x) => /debug/i.test(x.value)) : undefined);
      if (!v) continue;
      const [a, b, c, rest = ''] = [...fqbn.split(':').slice(0, 3), fqbn.split(':').slice(3).join(':')];
      const keep = rest.split(',').filter((x) => x && !x.startsWith(o.option + '='));
      return { fqbn: `${a}:${b}:${c}:${[...keep, `${o.option}=${v.value}`].join(',')}`, build_properties: [] };
    }
    return { fqbn, build_properties: [] };
  }

  /** Adds the project's compiler flags to those of the board package. */
  private async withFlags(instance: Any, fqbn: string, project: string, tuned: string[]): Promise<string[]> { return [...await this.flagged(instance, fqbn, project, tuned), ...upToDate(getSettings().dataDir, fqbn), ...[2, 3].flatMap((n) => repairOf(resource('repairs.json'), fqbn.split(':').slice(0, n).join(':')).properties ?? [])]; }
  private async flagged(instance: Any, fqbn: string, project: string, tuned: string[]): Promise<string[]> {
    if (!project) return tuned;
    const flags = engineFlags(project), p = tuned.length ? {} : (await this.boardDetails(fqbn, instance)).properties;
    return (tuned.length ? tuned : ['c', 'cpp'].map((x) => `compiler.${x}.extra_flags=${(p as Record<string, string>)[`compiler.${x}.extra_flags`] ?? ''}`)).map((x) => `${x} ${flags}`);
  }

  /** Writes the compile database without building; a real build cancels it. */
  private indexing?: Any;
  codeDatabase(a: { sketch: string; fqbn: string; profile?: string }): Promise<string> {
    return this.exclusive(async () => {
      const buildPath = this.buildPath(a.sketch, a.fqbn, a.profile);
      let err = '';
      checkProjectFile(a.sketch);
      try {
        await this.onInstance(a.sketch, a.profile, async (instance) => this.stream('Compile', {
          instance, fqbn: a.profile ? '' : a.fqbn, build_properties: await this.withFlags(instance, a.fqbn, readFlags(a.sketch), []), sketch_path: a.sketch, build_path: buildPath, warnings: getSettings().warnings, create_compilation_database_only: true,
        }, (m) => { if (m.message === 'err_stream') err += m.err_stream.toString('utf8'); }, (call) => { this.indexing = call; }));
      } catch (e) { throw new Error(err.trim() || cleanError(e)); } finally { this.indexing = undefined; }
      return buildPath;
    });
  }
  cancelBuild() { this.build?.cancel(); }

  /** Unchanged files are not compiled again, so their earlier warnings would silently vanish. */
  private warnings = new Map<string, { time: number; list: Diagnostic[] }>();
  private keepWarnings(buildPath: string, res: CompileResult, clean: boolean): Diagnostic[] {
    const old = clean ? undefined : this.warnings.get(buildPath);
    const key = (d: Diagnostic) => [d.file, d.line, d.column, d.message].join('|');
    const now = new Set(res.diagnostics.map(key));
    const unchanged = (f: string) => { try { return fs.statSync(f).mtimeMs < old!.time; } catch { return false; } };
    const kept = old ? old.list.filter((d) => !now.has(key(d)) && d.file && unchanged(d.file)) : [];
    const all = [...res.diagnostics, ...kept];
    this.warnings.set(buildPath, { time: Date.now() - res.ms, list: all.filter((d) => /warn/i.test(d.severity)) });
    return all;
  }

  /** What a network board asks for before an upload, for example its password. */
  async uploadFields(fqbn: string, port: string): Promise<{ name: string; label: string; secret: boolean }[]> {
    const protocol = this.portList().find((p) => p.address === port)?.protocol;
    if (!protocol || protocol === 'serial') return [];
    return (await this.unary('SupportedUserFields', { instance: this.instance, fqbn, protocol })).user_fields.map((f: Any) => ({ name: f.name, label: f.label, secret: f.secret }));
  }
  burnBootloader(a: { fqbn: string; port: string; programmer: string }): Promise<void> {
    return this.exclusive(() => this.withProgress('upload', () => {
      const s = getSettings(), port = this.portList().find((p) => p.address === a.port);
      return this.stream('BurnBootloader', {
        instance: this.instance, fqbn: a.fqbn, programmer: a.programmer, verbose: s.verbose, verify: s.verifyUpload, ...(port ? { port: { address: port.address, protocol: port.protocol, properties: port.properties } } : {}),
      }, (m) => { const text = (m.out_stream ?? m.err_stream)?.toString('utf8'); if (text) this.emit('output', { text, error: m.message === 'err_stream' }); }, (call) => { this.build = call; });
    }).finally(() => { this.build = undefined; }));
  }

  upload(a: UploadArgs): Promise<UploadResult> {
    return this.exclusive(async () => {
      const s = getSettings(), port = this.portList().find((p) => p.address === a.port);
      let next = a.port, log = '';
      this.progress({ task: 'upload', text: a.port ?? '', percent: 0, done: false });
      try {
        await this.onInstance(a.sketch, a.profile, (instance) => this.stream('Upload', {
          instance, fqbn: a.fqbn, sketch_path: a.sketch, import_dir: this.buildPath(a.sketch, a.fqbn, a.profile),
          port: port ? { address: port.address, label: port.label, protocol: port.protocol, protocol_label: port.protocolLabel, properties: port.properties, hardware_id: port.hardwareId }
            : a.port ? { address: a.port, protocol: 'serial' } : undefined,
          verbose: s.verbose, verify: s.verifyUpload, programmer: a.programmer ?? '', user_fields: a.fields ?? {},
        }, (m) => {
          const text = (m.out_stream ?? m.err_stream)?.toString('utf8');
          if (text) { log += text; this.emit('output', { text, error: m.message === 'err_stream' }); }
          if (m.message === 'result') next = m.result.updated_upload_port?.address || next;
        }, (call) => { this.build = call; }));
        this.progress({ task: 'upload', text: '', percent: 100, done: true });
        return { ok: true, port: next };
      } catch (e) {
        const error = cleanError(e);
        this.progress({ task: 'upload', text: error, percent: 0, done: true, failed: true });
        return { ok: false, error, missingTool: /STM32_?CubeProgrammer|STM32_Programmer_CLI/i.test(log + error) ? 'STM32CubeProgrammer' : undefined };
      } finally { this.build = undefined; }
    });
  }
}
