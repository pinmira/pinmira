// Hardware debugging: probe server (OpenOCD from the board package, or an external GDB
// server) plus the package's GDB. A simulated Pico is used the same way.
import { spawn, type ChildProcess } from 'node:child_process';
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import type { BreakPoint, ChipRegister, DebugState, DebugVar } from '../shared/api';
import { Gdb, quote, type Mi } from './gdb';
import { parseSvd, type SvdPeripheral } from './svd';

export interface DebugConfig { executable: string; toolchainPath: string; prefix: string; serverPath: string; scriptsDir: string; scripts: string[]; svd: string }

const freePort = () => new Promise<number>((ok, fail) => { const s = net.createServer(); s.once('error', fail); s.listen(0, '127.0.0.1', () => { const p = (s.address() as net.AddressInfo).port; s.close(() => ok(p)); }); });
const exeOf = (f: string) => [f, f + '.exe'].find((x) => fs.existsSync(x) && fs.statSync(x).isFile());

/** Turns the probe server's log into one of the causes a user can act on. */
export function probeProblem(log: string): string {
  if (/no device found|unable to find a matching|open failed|LIBUSB_ERROR_NOT_FOUND|No CMSIS-DAP|unable to open/i.test(log)) return 'PROBE_NOT_FOUND';
  if (/LIBUSB_ERROR_ACCESS|LIBUSB_ERROR_NOT_SUPPORTED/i.test(log)) return 'PROBE_DRIVER';
  if (/target voltage may be too low|init mode failed|unable to connect to the target|DAP init failed|cannot read IDR/i.test(log)) return 'PROBE_NO_TARGET';
  return log.split(/\r?\n/).filter((l) => /^Error/i.test(l)).slice(0, 3).join('\n') || log.slice(-400) || 'Debug server stopped';
}

export class DebugSession extends EventEmitter {
  private gdb?: Gdb;
  private server?: ChildProcess;
  private points = new Map<string, string>(); // file:line and condition, or the name of a variable -> GDB number
  private svd = ''; private chip?: SvdPeripheral[];
  private running = false;
  /** The task or core that stopped. */
  private thread = '1';
  private closing = false;

  private async startServer(c: DebugConfig): Promise<string> {
    const exe = exeOf(c.serverPath), port = await freePort();
    if (!exe) throw new Error('DEBUG_UNSUPPORTED');
    const args = [...(c.scriptsDir ? ['-s', c.scriptsDir] : []), '-c', `gdb_port ${port}`, '-c', 'tcl_port disabled', '-c', 'telnet_port disabled', ...c.scripts.flatMap((s) => ['-f', s])];
    const p = spawn(exe, args, { windowsHide: true });
    this.server = p;
    let log = '';
    await new Promise<void>((ok, fail) => {
      const t = setTimeout(() => fail(new Error(probeProblem(log))), 15000);
      const read = (d: Buffer) => { log += d; this.emit('log', String(d)); if (/Listening on port \d+ for gdb connections/i.test(log)) { clearTimeout(t); ok(); } };
      p.stdout.on('data', read); p.stderr.on('data', read);
      p.once('error', (e) => { clearTimeout(t); fail(e); });
      p.once('exit', () => { clearTimeout(t); fail(new Error(probeProblem(log))); if (!this.closing) void this.stop(probeProblem(log)); });
    });
    return `127.0.0.1:${port}`;
  }

  async start(c: DebugConfig, o: { points: BreakPoint[]; changes?: string[]; external?: string; load: boolean }) {
    this.svd = c.svd;
    const exe = exeOf(path.join(c.toolchainPath, c.prefix + '-gdb'));
    if (!exe) throw new Error('DEBUG_UNSUPPORTED');
    try {
      this.state({ status: 'starting' });
      const address = o.external || await this.startServer(c);
      const g = new Gdb(exe, c.executable);
      this.gdb = g;
      g.on('log', (l: string) => this.emit('log', l));
      g.on('running', () => { this.running = true; this.state({ status: 'running' }); });
      g.on('stopped', (v: Mi) => { this.running = false; void this.report(v); });
      g.on('exit', () => { if (!this.closing) void this.stop('GDB closed'); });
      await g.command('-gdb-set mi-async on');
      await g.command('-gdb-set pagination off');
      await g.command(`-target-select ${o.external ? 'remote' : 'extended-remote'} ${address}`);
      if (!o.external) await g.command(`-interpreter-exec console ${quote('monitor reset halt')}`);
      if (o.load) await g.command('-target-download', 120000);
      if (!o.external) await g.command(`-interpreter-exec console ${quote('monitor reset halt')}`);
      await this.breakpoints(o.points, o.changes);
      if (!o.points.length) await g.command('-break-insert -t setup').catch(() => {});
      await g.command('-exec-continue');
    } catch (e) { await this.stop(); throw e; }
  }

  async breakpoints(list: BreakPoint[], changes: string[] = []) {
    const g = this.gdb;
    if (!g) return;
    const key = (p: BreakPoint) => `${p.file}:${p.line}|${p.condition ?? ''}`, want = new Set([...list.map(key), ...changes.map((x) => '=' + x)]), wasRunning = this.running, wrong: string[] = [];
    if ([...want].every((k) => this.points.has(k)) && [...this.points.keys()].every((k) => want.has(k))) return;
    if (wasRunning) await this.interrupt(); // Many probes accept changes only while halted.
    for (const [k, n] of this.points) if (!want.has(k)) { await g.command(`-break-delete ${n}`).catch(() => {}); this.points.delete(k); }
    for (const p of list) {
      if (this.points.has(key(p))) continue;
      const at = quote(`${p.file.replace(/\\/g, '/').split('/').pop()}:${p.line}`), r = await g.command(`-break-insert -f ${p.condition ? `-c ${quote(p.condition)} ` : ''}${at}`).catch((e: Error) => { this.emit('log', e.message + '\n'); if (p.condition) wrong.push(p.condition); return undefined; });
      const n = (r?.bkpt as Mi | undefined)?.number;
      if (n) this.points.set(key(p), String(n));
    }
    for (const x of changes) {
      if (this.points.has('=' + x)) continue;
      const r = await g.command(`-break-watch ${quote(x)}`).catch((e: Error) => { this.emit('log', e.message + '\n'); return undefined; }), n = (r?.wpt as Mi | undefined)?.number;
      if (n) this.points.set('=' + x, String(n)); else wrong.push(x);
    }
    if (wasRunning) await g.command('-exec-continue');
    if (wrong.length) throw new Error('DEBUG_CONDITION: ' + wrong.join(', '));
  }
  private need(): Gdb { if (!this.gdb || this.running) throw new Error('NOT_PAUSED'); return this.gdb; }
  async assign(name: string, value: string, frame: number): Promise<DebugVar[]> {
    const g = this.need(); if (!value.trim() || /[\r\n]/.test(name + value)) throw new Error('DEBUG_VALUE');
    await g.command(`-stack-select-frame ${frame}`); await g.command(`-data-evaluate-expression ${quote(`${name} = ${value}`)}`);
    return this.locals(frame);
  }
  private async bytes(address: number | string, count: number): Promise<{ address: number; data: Buffer }> {
    const r = await this.need().command(`-data-read-memory-bytes ${typeof address === 'number' ? '0x' + address.toString(16) : quote(address)} ${count}`), m = (r.memory as Mi[] | undefined)?.[0];
    if (!m) throw new Error('DEBUG_MEMORY');
    return { address: Number(m.begin) + Number(m.offset ?? 0), data: Buffer.from(String(m.contents), 'hex') };
  }
  async memory(where: string, count: number): Promise<{ address: number; bytes: Uint8Array }> {
    // A plain variable means the place it is kept at.
    const at = /^[A-Za-z_]\w*$/.test(where.trim()) ? '&' + where.trim() : where.trim(); this.need();
    if (!at || /[\r\n]/.test(at)) throw new Error('DEBUG_MEMORY');
    const r = await this.bytes(at, Math.min(Math.max(count, 1), 4096)).catch(() => { throw new Error('DEBUG_MEMORY'); }); return { address: r.address, bytes: new Uint8Array(r.data) };
  }
  private registersOf(): SvdPeripheral[] { return this.chip ??= this.svd && fs.existsSync(this.svd) ? parseSvd(fs.readFileSync(this.svd, 'utf8')) : []; }
  peripherals() { return this.registersOf().map(({ name, group, description }) => ({ name, group, description })); }
  /** Every register is read on its own and in its own width: some may not be read at all, and a clock that is off must not hide the rest. */
  async peripheral(name: string, force?: string): Promise<ChipRegister[]> {
    this.need(); const p = this.registersOf().find((x) => x.name === name), out: ChipRegister[] = []; let bad = 0;
    for (const r of p?.registers ?? []) {
      const { skip, fields, ...rest } = r, read = skip !== 'write' && (!skip || force === r.name) && bad < 4; let value: number | undefined, big = 0n;
      if (read) { try { const d = (await this.bytes(r.address, r.bits / 8)).data; if (d.length === r.bits / 8) { big = d.reduceRight((n, b) => (n << 8n) | BigInt(b), 0n); value = Number(big); bad = 0; } else bad++; } catch (e) { if ((e as Error).message === 'NOT_PAUSED') throw e; bad++; } }
      out.push({ ...rest, ...(skip && value === undefined ? { skip } : {}), ...(value === undefined ? skip && !(read && skip) ? {} : { failed: true } : { value }), fields: fields.map(({ values, ...f }) => { const v = value === undefined ? undefined : Number((big >> BigInt(f.low)) & ((1n << BigInt(f.width)) - 1n)); return { ...f, ...(v === undefined ? {} : { value: v, ...(values[v] ? { meaning: values[v] } : {}) }) }; }) });
    }
    return out;
  }
  private interrupt(): Promise<void> {
    return new Promise((ok) => { const t = setTimeout(ok, 3000); this.gdb!.once('stopped', () => { clearTimeout(t); ok(); }); this.gdb!.command('-exec-interrupt --all').catch(() => { clearTimeout(t); ok(); }); });
  }

  private async report(v: Mi) {
    const g = this.gdb;
    if (!g) return;
    try {
      this.thread = String(v['thread-id'] ?? '1');
      const w = v.wpt as Mi | undefined, was = v.value as Mi | undefined, change = w && was ? { name: String(w.exp), before: String(was.old ?? ''), now: String(was.new ?? '') } : undefined;
      if (v.reason === 'watchpoint-scope') this.points.forEach((n, k) => { if (n === String(v.wpnum)) this.points.delete(k); }); // The variable is gone.
      const reason = String(v.reason ?? ''), signal = v['signal-meaning'] ? String(v['signal-meaning']) : undefined;
      const stack = ((await g.command('-stack-list-frames 0 30')).stack as Mi[] ?? []).map((f) => ({ level: Number(f.level), name: String(f.func ?? '??'), file: String(f.fullname ?? f.file ?? ''), line: Number(f.line ?? 0), address: String(f.addr ?? '') }));
      const locals = await this.locals(0), registers = await this.registers();
      if (this.closing || this.gdb !== g) return; // Stopped in the meantime: "paused" after "off" would block the window.
      this.state({ status: 'paused', reason, signal, change, frames: stack, frame: 0, variables: locals, registers });
    } catch (e) { this.emit('log', String(e) + '\n'); }
  }
  private async locals(frame: number): Promise<DebugVar[]> {
    const r = await this.gdb!.command(`-stack-list-variables --thread ${this.thread} --frame ${frame} --all-values`).catch(() => this.gdb!.command('-stack-list-variables --all-values'));
    return (r.variables as Mi[] ?? []).map((x) => ({ name: String(x.name), value: String(x.value ?? '') }));
  }
  private async registers(): Promise<DebugVar[]> {
    const names = (await this.gdb!.command('-data-list-register-names'))['register-names'] as string[];
    const values = (await this.gdb!.command('-data-list-register-values --skip-unavailable x'))['register-values'] as Mi[];
    return values.map((x) => ({ name: names[Number(x.number)], value: String(x.value) })).filter((x) => x.name && x.value.length < 24).slice(0, 40);
  }
  async frame(level: number): Promise<DebugVar[]> { await this.gdb?.command(`-stack-select-frame ${level}`); return this.locals(level); }
  async evaluate(expression: string): Promise<string> {
    if (!this.gdb || this.running) throw new Error('NOT_PAUSED');
    return String((await this.gdb.command(`-data-evaluate-expression ${quote(expression)}`)).value);
  }
  async command(c: 'continue' | 'pause' | 'next' | 'step' | 'finish') {
    const g = this.gdb;
    if (!g) return;
    if (c === 'pause') { if (this.running) await this.interrupt(); return; }
    if (this.running) return;
    await g.command(`-exec-${c}`);
  }
  private state(s: DebugState) { this.emit('state', s); }
  async stop(message?: string) {
    if (this.closing) return;
    this.closing = true;
    const g = this.gdb;
    if (g && !g.exited) {
      if (this.running) await this.interrupt();
      for (const n of this.points.values()) await g.command(`-break-delete ${n}`, 1500).catch(() => {});
      await g.command('-target-detach', 2000).catch(() => {}); // Lets the board run on.
      g.kill();
    }
    this.server?.kill();
    this.state({ status: 'off', reason: message });
  }
}
