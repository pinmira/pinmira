// Serial data model: raw bytes -> time-stamped lines -> plot samples. Kept outside React
// so high data rates do not cause re-renders; views read it on animation frames.
import type { SerialChunk } from '../../shared/api';

export interface Line { time: number; bytes: Uint8Array; sent?: boolean }
export const MAX_LINES = 200_000;
export const MAX_POINTS = 200_000;
const MAX_LINE_BYTES = 4096;
const decoder = new TextDecoder('utf-8');

/** A line inside a big shared block. One small object per line instead of a buffer of its own. */
class Stored implements Line {
  readonly time: number;
  private block: Uint8Array;
  private start: number;
  private end: number;
  constructor(time: number, block: Uint8Array, start: number, end: number) { this.time = time; this.block = block; this.start = start; this.end = end; }
  sent?: boolean;
  get size() { return this.end - this.start; }
  get bytes() { return this.block.subarray(this.start, this.end); }
}
const BLOCK = 256 * 1024;
const MAX_BYTES = 64 * 1024 * 1024;

export const lineText = (l: Line) => decoder.decode(l.bytes);
export const lineHex = (l: Line) => Array.from(l.bytes, (b) => b.toString(16).padStart(2, '0').toUpperCase()).join(' ');

/**
 * Accepted: "name=value" pairs, Teleplot ">name:value" (optionally ">name:millis:value§unit"), "name:value" pairs,
 * and bare numbers separated by comma, semicolon, tab or space. Anything else is not data.
 */
export function parseSamples(text: string): [string, number][] | undefined {
  const s = text.trim();
  if (!s) return undefined;
  if (s.startsWith('>')) {
    const m = /^>([^:]+):(?:(\d+(?:\.\d+)?):)?([-+]?[\d.]+(?:e[-+]?\d+)?)(?:§.*)?(?:\|.*)?$/i.exec(s);
    const v = m ? Number(m[3]) : NaN;
    return m && Number.isFinite(v) ? [[m[1], v]] : undefined;
  }
  if (s.includes('=')) {
    // "SENSOR,adc=1991,mv=1607,state=ok": a label may stand in front, values that are no numbers are left out.
    const pairs: [string, number][] = []; let words = 0;
    const list = s.replace(/\s*=\s*/g, '=').split(/[,;\s]+/).filter(Boolean);
    for (const [i, x] of list.entries()) {
      const m = /^([\p{L}_][\p{L}\w.%°/-]*)=([-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?)([a-z%°µ]{0,4})$/iu.exec(x);
      if (m) pairs.push([m[1], Number(m[2])]); else if (!/^[\p{L}_][\p{L}\w.%°/-]*=[^=]*$/u.test(x) && (i || ++words > 1)) return undefined;
    }
    return pairs.length ? pairs : undefined;
  }
  const out: [string, number][] = [];
  const parts = s.includes(':') ? s.split(/[,;\t]+|\s+(?=[^\s:]+:)/) : s.split(/[,;\s]+/);
  for (const raw of parts) {
    const p = raw.trim();
    if (!p) continue;
    const i = p.lastIndexOf(':');
    const v = p.slice(i + 1).trim();
    if (!/^[-+]?(\d+\.?\d*|\.\d+)(e[-+]?\d+)?$/i.test(v)) return undefined;
    out.push([i >= 0 ? p.slice(0, i).trim() : `#${out.length + 1}`, Number(v)]);
  }
  return out.length ? out : undefined;
}

export class StreamModel {
  lines: Line[] = [];
  /** The simulator writes here; data of a connected board is left out. */
  simulated = false;
  private bytes = 0;
  /** Number of lines removed from the front, so views can keep their scroll position. */
  removed = 0;
  version = 0;
  times: number[] = [];
  series = new Map<string, (number | null)[]>();
  private restTime = 0;
  private listeners = new Set<() => void>();

  subscribe = (f: () => void) => { this.listeners.add(f); return () => { this.listeners.delete(f); }; };
  private changed() { this.version++; for (const f of this.listeners) f(); }

  add(chunks: SerialChunk[]) {
    for (const c of chunks) this.addBytes(c.time, c.data);
    // Endless data without line ends is limited by its size, not by the number of lines.
    if (this.bytes > MAX_BYTES) { let n = 0; while (n < this.lines.length - 1 && this.bytes > MAX_BYTES * 0.8) this.bytes -= (this.lines[n++] as Stored).size; this.lines.splice(0, n); this.removed += n; }
    if (this.lines.length > MAX_LINES * 1.1) {
      const n = this.lines.length - MAX_LINES;
      for (let i = 0; i < n; i++) this.bytes -= (this.lines[i] as Stored).size;
      this.lines.splice(0, n); this.removed += n;
    }
    if (this.times.length > MAX_POINTS * 1.1) {
      const n = this.times.length - MAX_POINTS;
      this.times.splice(0, n);
      for (const v of this.series.values()) v.splice(0, n);
    }
    this.changed();
  }
  /** Copies bytes behind each other into blocks; a block is freed once all of its lines are gone. */
  private block = new Uint8Array(BLOCK);
  private used = 0;
  private restStart = 0;
  private keep(b: Uint8Array) {
    if (this.used + b.length > this.block.length) { // The unfinished line moves to the next block as a whole.
      const old = this.block.subarray(this.restStart, this.used);
      this.block = new Uint8Array(Math.max(BLOCK, old.length + b.length)); this.block.set(old);
      this.restStart = 0; this.used = old.length;
    }
    this.block.set(b, this.used); this.used += b.length;
  }
  private addBytes(time: number, data: Uint8Array) {
    let start = 0;
    while (start < data.length) {
      const pending = this.used - this.restStart, at = data.indexOf(10, start), limit = start + MAX_LINE_BYTES - pending;
      if (!pending) this.restTime = time;
      const cut = at >= 0 && at < limit ? at : limit <= data.length ? limit : -1;
      this.keep(data.subarray(start, cut < 0 ? data.length : cut));
      if (cut < 0) return;
      this.finish(this.restTime);
      start = cut === at ? cut + 1 : cut;
    }
  }
  private finish(time: number) {
    let end = this.used;
    if (end > this.restStart && this.block[end - 1] === 13) end--;
    const line = new Stored(time, this.block, this.restStart, end);
    this.lines.push(line); this.bytes += line.size;
    const s = end - this.restStart < 1000 ? parseSamples(lineText(line)) : undefined;
    this.restStart = this.used;
    if (s) this.sample(time, s);
  }
  private sample(time: number, values: [string, number][]) {
    const n = this.times.length;
    // uPlot needs strictly increasing time; several lines can arrive in the same millisecond.
    const prev = n ? this.times[n - 1] : 0;
    this.times.push(Math.max(time / 1000, prev + 1e-5));
    for (const [name] of values) if (!this.series.has(name) && this.series.size < 64) this.series.set(name, new Array(n).fill(null));
    const row = new Map(values);
    for (const [name, list] of this.series) list.push(row.get(name) ?? null);
  }
  /** Text that has no line ending yet, such as a prompt. */
  get partial(): Line | undefined { return this.used > this.restStart ? new Stored(this.restTime, this.block, this.restStart, this.used) : undefined; }
  addSent(text: Uint8Array) { const l = new Stored(Date.now(), text.slice(), 0, text.length); l.sent = true; this.lines.push(l); this.bytes += l.size; this.changed(); }
  clear() {
    this.removed += this.lines.length;
    this.lines = []; this.bytes = 0; this.block = new Uint8Array(BLOCK); this.used = this.restStart = 0; this.times = []; this.series = new Map();
    this.changed();
  }
  clearPlot() { this.times = []; this.series = new Map(); this.changed(); }

  csv(from = -Infinity, to = Infinity): string {
    const names = [...this.series.keys()];
    const q = (s: string) => (/[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s);
    const rows = [['time_iso', 'time_s', ...names.map(q)].join(',')];
    this.times.forEach((x, i) => {
      if (x < from || x > to) return;
      rows.push([new Date(x * 1000).toISOString(), (x - this.times[0]).toFixed(5), ...names.map((n) => this.series.get(n)![i] ?? '')].join(','));
    });
    return rows.join('\n') + '\n';
  }
}
export const stream = new StreamModel();
