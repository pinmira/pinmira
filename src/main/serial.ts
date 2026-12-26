// Serial port access. Bytes are time-stamped here, as they arrive, and sent to the UI in
// batches. Nothing is decoded, so hex view and logging always see the original bytes.
import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import { SerialPort } from 'serialport';
import type { SerialChunk, SerialOptions, SerialState } from '../shared/api';

const FLUSH_MS = 25;
const MAX_PENDING = 8 * 1024 * 1024; // If the UI stalls, drop and count instead of using up memory.

export class SerialService extends EventEmitter {
  private port?: SerialPort;
  private options?: SerialOptions;
  private pending: SerialChunk[] = [];
  private pendingBytes = 0;
  private timer?: NodeJS.Timeout;
  private log?: fs.WriteStream;
  private logPath?: string;
  private logSize = 0;
  private logLimit = 0;
  private logPart = 1;
  private server?: net.Server;
  private clients = new Set<net.Socket>();
  private dropped = 0;
  private total = 0;
  /** Last part of the stream, for a window that opens later. */
  private recent: SerialChunk[] = [];
  private recentBytes = 0;

  /** Takes what arrives instead of the monitor, while a tool talks to the board. */
  tap?: (d: Uint8Array) => void;

  get current() { return this.port?.isOpen ? this.options : undefined; }

  async open(o: SerialOptions): Promise<void> {
    await this.close();
    const port = new SerialPort({ path: o.path, baudRate: o.baudRate, dataBits: o.dataBits, parity: o.parity, stopBits: o.stopBits, autoOpen: false, highWaterMark: 256 * 1024 });
    await new Promise<void>((ok, fail) => port.open((e) => (e ? fail(e) : ok())));
    this.port = port; this.options = { ...o }; this.dropped = 0; this.total = 0; this.recent = []; this.recentBytes = 0;
    port.on('data', (d: Buffer) => this.receive(d));
    port.on('close', (e: Error | null) => { if (this.port === port) { this.port = undefined; this.report(e?.message ?? 'closed'); } });
    port.on('error', (e: Error) => this.report(e.message));
    await new Promise<void>((ok) => port.set({ dtr: o.dtr, rts: o.rts }, () => ok())); // Not every adapter supports this.
    this.report();
  }

  /** Never hangs: a driver that does not answer is given up after two seconds. */
  async close(): Promise<void> {
    const p = this.port;
    this.port = undefined;
    this.flush();
    if (p?.isOpen) await Promise.race([new Promise<void>((ok) => p.close(() => ok())), new Promise<void>((ok) => setTimeout(ok, 2000))]);
    if (p) this.report('closed');
  }

  write(data: Uint8Array): Promise<void> {
    const p = this.port;
    if (!p) return Promise.reject(new Error('PORT_CLOSED'));
    return new Promise((ok, fail) => p.write(Buffer.from(data), (e) => (e ? fail(e) : ok())));
  }
  signals(s: { dtr?: boolean; rts?: boolean }): Promise<void> {
    const p = this.port;
    if (!p || !this.options) return Promise.reject(new Error('PORT_CLOSED'));
    const o = Object.assign(this.options, s);
    return new Promise((ok, fail) => p.set({ dtr: o.dtr, rts: o.rts }, (e) => (e ? fail(e) : ok())));
  }

  receive(d: Uint8Array) { if (this.tap) this.tap(d); else this.show(d); }
  show(d: Uint8Array) {
    this.total += d.length;
    this.writeLog(d);
    // A program that does not read is dropped instead of filling the memory.
    for (const c of this.clients) if (c.writableLength > MAX_PENDING) c.destroy(); else c.write(d);
    if (this.pendingBytes + d.length > MAX_PENDING) { this.dropped += d.length; return; }
    this.pending.push({ time: Date.now(), data: d });
    this.pendingBytes += d.length;
    this.timer ??= setTimeout(() => this.flush(), FLUSH_MS);
  }
  private flush() {
    clearTimeout(this.timer); this.timer = undefined;
    if (!this.pending.length) return;
    const list = this.pending;
    this.pending = []; this.pendingBytes = 0;
    this.emit('data', list);
    for (const c of list) { this.recent.push(c); this.recentBytes += c.data.length; }
    while (this.recentBytes > 1024 * 1024) this.recentBytes -= this.recent.shift()!.data.length;
  }

  private writeLog(d: Uint8Array) {
    if (!this.log) return;
    if (this.logLimit && this.logSize && this.logSize + d.length > this.logLimit) { this.log.end(); this.openLog(this.logPath!.replace(/(_\d+)?\.log$/, `_${++this.logPart}.log`)); }
    this.logSize += d.length;
    this.log.write(d);
  }
  private openLog(file: string) {
    this.logPath = file; this.logSize = 0;
    const log = this.log = fs.createWriteStream(file);
    log.on('error', (e) => { if (this.log !== log) return; this.log = undefined; this.logPath = undefined; this.report(e.message); });
    this.report();
  }

  /** Raw serial data over TCP, for scripts and other tools. Only this computer can connect. */
  async share(on: boolean): Promise<void> {
    for (const c of this.clients) c.destroy();
    this.server?.close(); this.server = undefined;
    if (on) {
      const s = net.createServer((c) => {
        this.clients.add(c);
        let first = true;
        c.on('data', (d) => {
          // A web page in any browser can reach this port, but only with HTTP. It must not control the board.
          if (first && /^(GET|POST|PUT|HEAD|DELETE|OPTIONS|PATCH|CONNECT|TRACE|PRI) [/*\w]/.test((d as Buffer).subarray(0, 16).toString('latin1'))) { c.destroy(); return; }
          first = false;
          void this.write(d as Buffer).catch(() => {});
        });
        c.on('error', () => c.destroy()); c.on('close', () => this.clients.delete(c));
      });
      await new Promise<void>((ok, fail) => { s.once('error', fail); s.listen(0, '127.0.0.1', ok); });
      this.server = s;
    }
    this.report();
  }

  /** With a limit, the log goes on in a new numbered file when the current one is full. */
  startLog(dir: string, limit = 0): string {
    this.stopLog();
    this.logLimit = limit; this.logPart = 1;
    fs.mkdirSync(dir, { recursive: true });
    const file = path.join(dir, `serial_${new Date().toISOString().replace(/[:T]/g, '-').slice(0, 19)}.log`);
    this.openLog(file);
    return file;
  }
  stopLog() { this.log?.end(); this.log = undefined; this.logPath = undefined; this.report(); }

  now() { return { state: this.state(), recent: this.recent }; }
  report(reason?: string) { this.emit('state', this.state(reason)); }
  private state(reason?: string): SerialState {
    return { open: !!this.port?.isOpen, path: this.options?.path ?? '', reason, logging: this.logPath, shared: (this.server?.address() as net.AddressInfo | null | undefined)?.port, dropped: this.dropped, total: this.total };
  }
}
