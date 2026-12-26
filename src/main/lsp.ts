// Runs clangd for the open project and speaks LSP with it. Compile commands are sent over
// the protocol, so nothing is written into the user's folder.
import { execFileSync, spawn, type ChildProcess } from 'node:child_process';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import type { CodeNote } from '../shared/api';
import { projectCommands, type Commands } from './codedb';
import { readText } from './files';

type Any = any; // LSP messages are plain JSON.
const key = (f: string) => path.resolve(f).toLowerCase();

export function findClangd(bundled: string): string | undefined {
  const win = process.platform === 'win32', name = win ? 'clangd.exe' : 'clangd';
  const list = [process.env.PINMIRA_CLANGD, path.join(bundled, 'clangd', 'bin', name), path.join(bundled, name),
    ...(process.env.PATH ?? '').split(path.delimiter).map((d) => path.join(d, name)),
    // Arduino IDE 2 ships one; it is only run, never changed.
    ...(win ? [process.env.ProgramFiles, process.env.LOCALAPPDATA && path.join(process.env.LOCALAPPDATA, 'Programs')].filter(Boolean).map((d) => path.join(d!, 'Arduino IDE', 'resources', 'app', 'lib', 'backend', 'resources', name)) : [])];
  return list.find((f): f is string => !!f && fs.existsSync(f));
}

export class CodeService extends EventEmitter {
  private proc?: ChildProcess;
  private buf = Buffer.alloc(0);
  private n = 1;
  private waiting = new Map<number, { ok: (v: Any) => void; fail: (e: Error) => void }>();
  private docs = new Map<string, { path: string; text: string; version: number }>();
  private ready?: Promise<void>;
  private info?: Commands;
  private sketch = '';
  private crashes: number[] = [];
  version = '';
  constructor(private bundled: string) { super(); }

  /** Loads the commands of a finished build and (re)starts clangd when needed. */
  async load(sketch: string, buildPath: string): Promise<void> {
    const exe = findClangd(this.bundled);
    if (!exe) throw new Error('NO_CLANGD');
    const next = await projectCommands(sketch, buildPath);
    if (this.sketch !== sketch) { this.stop(); this.sketch = sketch; }
    const old = this.info;
    this.info = next;
    if (!this.proc) this.spawn(exe);
    await this.ready;
    const changed: Record<string, Any> = {};
    for (const [f, a] of next.commands) if (old?.commands.get(f)?.join('\0') !== a.join('\0') || !this.docs.has(key(f))) changed[f] = { workingDirectory: next.directory, compilationCommand: a };
    if (Object.keys(changed).length) this.notify('workspace/didChangeConfiguration', { settings: { compilationDatabaseChanges: changed } });
    // Opening every project file makes "find references" and problems cover all of them.
    for (const f of [...next.commands.keys()].slice(0, 80)) {
      const d = this.docs.get(key(f));
      if (!d) { let text: string; try { text = readText(f); } catch { continue; } this.sync(f, text); } // A file that is gone, or no text, must not stop the others.
      else if (changed[f]) this.notify('textDocument/didChange', { textDocument: { uri: pathToFileURL(d.path).href, version: ++d.version }, contentChanges: [{ text: d.text }], wantDiagnostics: true, forceRebuild: true });
    }
  }

  private spawn(exe: string) {
    try { this.version = /version (\S+)/.exec(execFileSync(exe, ['--version'], { encoding: 'utf8', windowsHide: true, timeout: 10000 }))?.[1] ?? ''; } catch { this.version = ''; }
    const p = spawn(exe, ['--clang-tidy', '--background-index=false', '--header-insertion=never', '--completion-style=detailed', '--fallback-style=Google', '--pch-storage=memory', '--log=error', '-j=3'], { windowsHide: true });
    this.proc = p; this.buf = Buffer.alloc(0); this.docs.clear();
    p.stdout!.on('data', (d: Buffer) => { if (this.proc === p) this.read(d); });
    p.stderr!.on('data', () => {});
    p.stdin!.on('error', () => {});
    const gone = () => {
      if (this.proc !== p) return;
      this.proc = undefined;
      for (const w of this.waiting.values()) w.fail(new Error('clangd stopped'));
      this.waiting.clear();
      const now = Date.now(), open = [...this.docs.values()], info = this.info;
      this.crashes = [...this.crashes.filter((x) => now - x < 120000), now];
      if (this.crashes.length > 3 || !info) { this.emit('state', 'failed'); return; }
      // Restart with the unsaved text the user had on screen.
      setTimeout(() => {
        if (this.proc || this.info !== info) return;
        this.spawn(exe);
        void this.ready!.then(() => {
          this.notify('workspace/didChangeConfiguration', { settings: { compilationDatabaseChanges: Object.fromEntries([...info.commands].map(([f, a]) => [f, { workingDirectory: info.directory, compilationCommand: a }])) } });
          for (const d of open) this.sync(d.path, d.text);
        }).catch(() => {});
      }, 500);
    };
    p.once('exit', gone); p.once('error', gone);
    this.ready = this.request('initialize', {
      processId: process.pid, rootUri: pathToFileURL(this.sketch).href,
      capabilities: { textDocument: { completion: { completionItem: { snippetSupport: true, documentationFormat: ['markdown'] } }, hover: { contentFormat: ['markdown'] }, documentSymbol: { hierarchicalDocumentSymbolSupport: true }, codeAction: { codeActionLiteralSupport: { codeActionKind: { valueSet: ['quickfix'] } } }, publishDiagnostics: { codeActionsInline: true } }, offsetEncoding: ['utf-16'] },
    }).then(() => { this.notify('initialized', {}); this.emit('state', 'ready'); });
    this.ready.catch(() => {});
  }

  private read(d: Buffer) {
    this.buf = Buffer.concat([this.buf, d]);
    for (;;) {
      const i = this.buf.indexOf('\r\n\r\n');
      if (i < 0) return;
      const n = Number(/Content-Length: (\d+)/i.exec(this.buf.subarray(0, i).toString())?.[1]);
      if (!Number.isFinite(n) || n < 0) { this.buf = this.buf.subarray(i + 4); continue; } // A damaged header; the next good one follows.
      if (this.buf.length < i + 4 + n) return;
      const body = this.buf.subarray(i + 4, i + 4 + n).toString('utf8'); this.buf = this.buf.subarray(i + 4 + n);
      let m: Any; try { m = JSON.parse(body); } catch { continue; }
      if (m.method && m.id !== undefined) this.write({ id: m.id, result: null });
      else if (m.method === 'textDocument/publishDiagnostics') this.diagnostics(m.params);
      else if (m.id !== undefined) { const w = this.waiting.get(m.id); this.waiting.delete(m.id); if (m.error) w?.fail(new Error(m.error.message)); else w?.ok(m.result); }
    }
  }
  private diagnostics(p: Any) {
    const file = fileURLToPath(p.uri), d = this.docs.get(key(file));
    if (!d || (p.version !== undefined && p.version < d.version)) return;
    const list = (p.diagnostics as Any[]).filter((x) => {
      if (/^In included file|too many errors/.test(x.message)) return false;
      // The engine adds prototypes for these when it builds; the checker cannot see them.
      const name = /use of undeclared identifier '(\w+)'/i.exec(x.message)?.[1];
      return !(name && this.info?.skipped.includes(name));
    });
    this.emit('diagnostics', { file: d.path, list: list.map((x): CodeNote => ({
      severity: x.severity === 1 ? 'ERROR' : x.severity === 2 ? 'WARNING' : 'INFO', message: x.message.replace(/ \(fix(es)? available\)$/, ''), file: d.path, line: x.range.start.line + 1, column: x.range.start.character + 1,
      endLine: x.range.end.line + 1, endColumn: x.range.end.character + 1, source: x.source ?? 'clang', code: String(x.code ?? ''), raw: x.message,
    })) });
  }

  private write(o: Any) { const s = Buffer.from(JSON.stringify({ jsonrpc: '2.0', ...o })); this.proc?.stdin?.write(Buffer.concat([Buffer.from(`Content-Length: ${s.length}\r\n\r\n`), s])); }
  private notify(method: string, params: Any) { this.write({ method, params }); }
  private request(method: string, params: Any): Promise<Any> {
    if (!this.proc) return Promise.reject(new Error('clangd stopped'));
    const id = this.n++;
    return new Promise((ok, fail) => { this.waiting.set(id, { ok, fail }); this.write({ id, method, params }); });
  }

  /** Tells clangd the current text of a file, saved or not. */
  sync(file: string, text: string) {
    if (!this.proc) return;
    const d = this.docs.get(key(file)), uri = (f: string) => pathToFileURL(f).href;
    if (!d) {
      if (![...(this.info?.commands.keys() ?? [])].some((f) => key(f) === key(file))) return; // Not a file of this project.
      this.docs.set(key(file), { path: file, text, version: 1 });
      this.notify('textDocument/didOpen', { textDocument: { uri: uri(file), languageId: /\.c$/i.test(file) ? 'c' : 'cpp', version: 1, text } });
    } else if (d.text !== text) {
      d.text = text;
      this.notify('textDocument/didChange', { textDocument: { uri: uri(d.path), version: ++d.version }, contentChanges: [{ text }] });
    }
  }
  /** Position-based requests only; the file must belong to the project. */
  async query(method: string, file: string, params: Record<string, unknown>): Promise<unknown> {
    if (!/^textDocument\/(completion|hover|definition|references|rename|signatureHelp|documentSymbol|formatting|rangeFormatting|codeAction)$/.test(method)) throw new Error('Unknown request');
    const d = this.docs.get(key(file));
    if (!this.proc || !d) return null;
    await this.ready;
    return this.request(method, { textDocument: { uri: pathToFileURL(d.path).href }, ...params });
  }
  stop() { const p = this.proc; this.proc = undefined; this.info = undefined; this.docs.clear(); for (const w of this.waiting.values()) w.fail(new Error('clangd stopped')); this.waiting.clear(); p?.kill(); }
}
