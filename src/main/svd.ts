// Reads SVD files: the description of all registers of a chip, made by its maker and shipped with the board
// package. Only what the debugger shows is kept.
import fs from 'node:fs';
import path from 'node:path';

export interface SvdField { name: string; low: number; width: number; description: string; /** Names of single values. */ values: Record<number, string> }
export interface SvdRegister { name: string; address: number; bits: number; description: string; /** Reading it gives nothing, or changes something in the chip. */ skip?: 'write' | 'read'; fields: SvdField[] }
export interface SvdPeripheral { name: string; group: string; description: string; base: number; registers: SvdRegister[] }

interface Node { tag: string; from?: string; text: string; kids: Node[] }
const ENTITY: Record<string, string> = { lt: '<', gt: '>', amp: '&', quot: '"', apos: "'" };
const plain = (s: string) => s.replace(/&(?:#x([0-9a-f]+)|#(\d+)|(\w+));/gi, (m, h, d, n) => (h ? String.fromCodePoint(parseInt(h, 16)) : d ? String.fromCodePoint(Number(d)) : ENTITY[n] ?? m)).replace(/\s+/g, ' ').trim();
function parse(xml: string): Node {
  const root: Node = { tag: '', text: '', kids: [] }, stack = [root];
  for (const m of xml.matchAll(/<!--[\s\S]*?-->|<[?!][^>]*>|<(\/?)([\w:.-]+)([^>]*?)(\/?)>|([^<]+)/g)) {
    const top = stack[stack.length - 1];
    if (m[5] !== undefined) { top.text += m[5]; continue; }
    if (!m[2]) continue;
    if (m[1]) { if (stack.length > 1) stack.pop(); continue; }
    const n: Node = { tag: m[2], text: '', kids: [], from: /derivedFrom\s*=\s*"([^"]*)"/.exec(m[3])?.[1] };
    top.kids.push(n); if (!m[4]) stack.push(n);
  }
  return root;
}
const kid = (n: Node, tag: string) => n.kids.find((k) => k.tag === tag), all = (n: Node | undefined, tag: string) => n?.kids.filter((k) => k.tag === tag) ?? [];
const text = (n: Node, tag: string) => plain(kid(n, tag)?.text ?? '');
const num = (s: string): number | undefined => { const t = s.replace(/_/g, '').toLowerCase(); if (!t) return undefined; const v = /^(#|0b)[01x]+$/.test(t) ? parseInt(t.replace(/^(#|0b)/, '').replace(/x/g, '0'), 2) : Number(t.replace(/^\+/, '')); return Number.isFinite(v) ? v : undefined; };
/** Data registers whose reading takes a byte away or clears a flag, in files that do not say so. */
const TAKES = /(^|_)(DR|RDR|RXDR|RXD|RBR|POPR|DATA|IAR|IIR)\d*$|FIFO/i;

/** Entries with "dim" stand for several of the same kind: "CH%s_CTRL" or "BUF[%s]". */
function* copies(n: Node, name: string): Generator<{ name: string; at: number }> {
  const count = num(text(n, 'dim')); if (!count) { yield { name, at: 0 }; return; }
  const step = num(text(n, 'dimIncrement')) ?? 0, range = /^(\d+)-(\d+)$/.exec(text(n, 'dimIndex')), names = range ? Array.from({ length: count }, (_, i) => String(Number(range[1]) + i)) : text(n, 'dimIndex') ? text(n, 'dimIndex').split(',').map((x) => x.trim()) : [];
  for (let i = 0; i < Math.min(count, 256); i++) yield { name: name.replace('[%s]', names[i] ?? String(i)).replace('%s', names[i] ?? String(i)), at: i * step };
}
/** An entry that is derived takes over everything it does not say itself. `seen` ends a circle of entries that name each other. */
const derive = (n: Node, among: Node[], seen = new Set<Node>()): Node => { seen.add(n); const f = n.from && among.find((x) => x !== n && text(x, 'name') === n.from!.split('.').pop()); if (!f || seen.has(f)) return n; const base = derive(f, among, seen), own = new Set(n.kids.map((k) => k.tag)); return { ...n, from: undefined, kids: [...n.kids, ...base.kids.filter((k) => !own.has(k.tag))] }; };

function fields(r: Node): SvdField[] {
  const list = all(kid(r, 'fields'), 'field');
  return list.map((x) => derive(x, list)).flatMap((f) => {
    const range = /\[(\d+):(\d+)\]/.exec(text(f, 'bitRange')), low = num(text(f, 'bitOffset')) ?? num(text(f, 'lsb')) ?? Number(range?.[2] ?? 0), high = num(text(f, 'msb')) ?? (range ? Number(range[1]) : low + (num(text(f, 'bitWidth')) ?? 1) - 1), values: Record<number, string> = {};
    for (const e of all(kid(f, 'enumeratedValues'), 'enumeratedValue')) { const v = num(text(e, 'value')); if (v !== undefined) values[v] = text(e, 'description') || text(e, 'name'); }
    return [...copies(f, text(f, 'name'))].map((c) => ({ name: c.name, low: low + c.at, width: high - low + 1, description: text(f, 'description'), values }));
  }).sort((a, b) => b.low - a.low);
}
function registers(n: Node, base: number, prefix: string, bits: number): SvdRegister[] {
  const list = n.kids.filter((k) => k.tag === 'register' || k.tag === 'cluster');
  return list.map((x) => derive(x, list.filter((y) => y.tag === x.tag))).flatMap((r) => [...copies(r, text(r, 'name'))].flatMap((c) => {
    const address = base + (num(text(r, 'addressOffset')) ?? 0) + c.at, size = num(text(r, 'size')) ?? bits;
    if (r.tag === 'cluster') return registers(r, address, prefix + c.name + '_', size);
    const access = text(r, 'access'), skip = /^write/i.test(access) ? 'write' as const : kid(r, 'readAction') || all(kid(r, 'fields'), 'field').some((f) => kid(f, 'readAction')) || TAKES.test(c.name) ? 'read' as const : undefined;
    return [{ name: prefix + c.name, address: address >>> 0, bits: [8, 16, 32, 64].includes(size) ? size : 32, description: text(r, 'description'), ...(skip ? { skip } : {}), fields: fields(r) }];
  }));
}
export function parseSvd(xml: string): SvdPeripheral[] {
  const device = kid(parse(xml), 'device'); if (!device) return [];
  const list = all(kid(device, 'peripherals'), 'peripheral'), bits = num(text(device, 'size')) ?? num(text(device, 'width')) ?? 32;
  return list.map((x) => derive(x, list)).flatMap((p) => [...copies(p, text(p, 'name'))].map((c) => {
    const base = (num(text(p, 'baseAddress')) ?? 0) + c.at, regs = kid(p, 'registers');
    return { name: c.name, group: text(p, 'groupName'), description: text(p, 'description'), base, registers: regs ? registers(regs, base, '', num(text(p, 'size')) ?? bits).sort((a, b) => a.address - b.address) : [] };
  })).filter((p) => p.registers.length).sort((a, b) => a.name.localeCompare(b.name, 'en', { numeric: true }));
}
/** The file the package names; the Pico package has one, but does not name it. */
export function findSvd(named: string, platform = '', chip = ''): string | undefined {
  if (named && fs.existsSync(named)) return named;
  const d = path.join(platform, 'pico-sdk', 'src', chip.toLowerCase(), 'hardware_regs'); if (!platform || !/^rp2\d+/i.test(chip) || !fs.existsSync(d)) return undefined;
  const f = fs.readdirSync(d).find((x) => /\.svd$/i.test(x)); return f && path.join(d, f);
}
