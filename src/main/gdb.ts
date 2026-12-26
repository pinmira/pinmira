// Small GDB/MI client. Commands carry a token; everything else arrives as events.
import { spawn, type ChildProcess } from 'node:child_process';
import { EventEmitter } from 'node:events';
import { createInterface } from 'node:readline';

export type Mi = { [k: string]: MiValue };
export type MiValue = string | Mi | MiValue[];

export function parseMi(s: string): Mi {
  let i = 0;
  const text = (): string => {
    const bytes: number[] = [];
    i++;
    while (i < s.length && s[i] !== '"') {
      if (s[i] !== '\\') { bytes.push(...Buffer.from(s[i++], 'utf8')); continue; }
      const c = s[++i];
      if (/[0-7]/.test(c)) { bytes.push(parseInt(s.slice(i, i + 3), 8)); i += 3; } // UTF-8 comes as octal bytes.
      else { bytes.push((({ n: '\n', t: '\t', r: '\r' }) as Record<string, string>)[c]?.charCodeAt(0) ?? c.charCodeAt(0)); i++; }
    }
    i++;
    return Buffer.from(bytes).toString('utf8');
  };
  const name = () => { let a = ''; while (i < s.length && s[i] !== '=') a += s[i++]; i++; return a; };
  const value = (): MiValue => {
    if (s[i] === '"') return text();
    if (s[i] === '{') { const o: Mi = {}; i++; while (i < s.length && s[i] !== '}') { const n = name(); o[n] = value(); if (s[i] === ',') i++; } i++; return o; }
    const list: MiValue[] = [];
    i++;
    while (i < s.length && s[i] !== ']') { if (/[a-z_]/i.test(s[i])) { name(); } list.push(value()); if (s[i] === ',') i++; }
    i++;
    return list;
  };
  const root: Mi = {};
  while (i < s.length) { if (s[i] === ',') i++; const n = name(); if (!n) break; root[n] = value(); }
  return root;
}

export class Gdb extends EventEmitter {
  private n = 1;
  private waiting = new Map<number, { ok: (v: Mi) => void; fail: (e: Error) => void }>();
  private proc: ChildProcess;
  exited = false;

  constructor(exe: string, elf: string) {
    super();
    // The program goes on the command line: paths sent over stdin break with non-ASCII letters.
    this.proc = spawn(exe, ['--interpreter=mi3', '-q', '-nx', elf], { windowsHide: true });
    createInterface({ input: this.proc.stdout! }).on('line', (l) => this.line(l));
    this.proc.stderr!.on('data', (d) => this.emit('log', String(d)));
    const end = (e?: Error) => { if (this.exited) return; this.exited = true; for (const w of this.waiting.values()) w.fail(e ?? new Error('GDB closed')); this.waiting.clear(); this.emit('exit'); };
    this.proc.on('exit', () => end());
    this.proc.on('error', end);
  }
  private line(l: string) {
    const m = /^(\d*)([\^*+=])([a-z-]+)(?:,(.*))?$/.exec(l);
    if (!m) { if (/^[~@&]"/.test(l)) this.emit('log', parseMi('m=' + l.slice(1)).m as string); return; }
    const v = m[4] ? parseMi(m[4]) : {};
    if (m[2] !== '^') { this.emit(m[3], v); return; }
    const w = this.waiting.get(Number(m[1]));
    this.waiting.delete(Number(m[1]));
    if (m[3] === 'error') w?.fail(new Error(String(v.msg))); else w?.ok(v);
  }
  command(c: string, ms = 20000): Promise<Mi> {
    if (this.exited) return Promise.reject(new Error('GDB closed'));
    if (/[\r\n]/.test(c)) return Promise.reject(new Error('A command is one line')); // Whatever comes after a line break would be a second command.
    const id = this.n++;
    return new Promise((ok, fail) => {
      const t = setTimeout(() => { this.waiting.delete(id); fail(new Error(`GDB did not answer: ${c}`)); }, ms);
      this.waiting.set(id, { ok: (v) => { clearTimeout(t); ok(v); }, fail: (e) => { clearTimeout(t); fail(e); } });
      this.proc.stdin!.write(`${id}${c}\n`);
    });
  }
  kill() { this.proc.kill(); }
}
export const quote = (s: string) => `"${s.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
