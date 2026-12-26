// Turns the addresses an ESP board prints when it crashes into source lines.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { CrashFrame } from '../shared/api';
import { nmPath } from './symbols';

/** Finds the crash report in monitor text and returns its code addresses, newest report only. */
export function crashAddresses(text: string): string[] {
  const out: string[] = [], add = (a: string) => { const v = '0x' + a.replace(/^0x/i, '').toLowerCase(); if (!out.includes(v)) out.push(v); };
  const at = Math.max(text.lastIndexOf('Guru Meditation'), text.lastIndexOf('Exception ('), text.lastIndexOf('Soft WDT reset'), text.lastIndexOf('abort() was called'), text.lastIndexOf('assert failed'));
  const s = at >= 0 ? text.slice(at) : text;
  for (const m of s.matchAll(/\b(?:epc1=|PC\s*:\s*|MEPC\s*:\s*|abort\(\) was called at PC\s+)(0x[0-9a-f]{8})/gi)) add(m[1]);
  for (const m of s.matchAll(/\bBacktrace:\s*((?:0x[0-9a-f]{8}:0x[0-9a-f]{8}\s*)+)/gi)) for (const p of m[1].trim().split(/\s+/)) add(p.split(':')[0]);
  for (const m of s.matchAll(/\bRA\s*:\s*(0x[0-9a-f]{8})/gi)) add(m[1]);
  // ESP8266 prints the raw stack; only words that point into program memory can be calls.
  const stack = />>>stack>>>([\s\S]*?)(?:<<<stack<<<|$)/.exec(s)?.[1] ?? '';
  for (const l of stack.split('\n')) for (const w of l.replace(/^[^:]*:/, '').match(/\b40[12][0-9a-f]{5}\b/gi) ?? []) add(w);
  return out.filter((a) => a !== '0x00000000').slice(0, 60);
}

export async function decodeCrash(text: string, buildPath: string, props: Record<string, string>): Promise<CrashFrame[]> {
  const addresses = crashAddresses(text), elf = fs.readdirSync(buildPath).find((f) => f.endsWith('.elf')), nm = nmPath(props);
  if (!addresses.length) return [];
  if (!elf || !nm) throw new Error('NO_SYMBOL_TOOL');
  const exe = nm.replace(/nm(\.exe)?$/, 'addr2line$1');
  const out = await new Promise<string>((ok, fail) => execFile(exe, ['-f', '-C', '-e', path.join(buildPath, elf), ...addresses], { windowsHide: true, maxBuffer: 16 * 1024 * 1024 }, (e, o) => (e && !o ? fail(e) : ok(o))));
  const lines = out.split(/\r?\n/);
  return addresses.map((address, i): CrashFrame => {
    const m = /^(.*):(\d+|\?)(?: \(.*\))?$/.exec(lines[i * 2 + 1] ?? '');
    return { address, name: lines[i * 2] ?? '??', file: m && !m[1].startsWith('??') ? path.normalize(m[1]) : '', line: Number(m?.[2]) || 0 };
  }).filter((f) => f.name !== '??' || f.file);
}
