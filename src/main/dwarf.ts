// Debug information for the AVR simulator, read from the text output of the toolchain's
// objdump: source lines, global variables, and per function its frame and local variables.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { LineEntry, SimFunction, SimInfo, SimLocal, SimPlace, SimType, SimVar } from '../shared/api';

const exeOf = (f: string) => [f, f + '.exe'].find((x) => fs.existsSync(x) && fs.statSync(x).isFile());
function objdump(elf: string, props: Record<string, string>, what: string): Promise<string> {
  const exe = exeOf(path.join(props['compiler.path'] ?? '', 'avr-objdump'));
  if (!exe) return Promise.reject(new Error('NO_SYMBOL_TOOL'));
  return new Promise((ok, fail) => execFile(exe, [`--dwarf=${what}`, elf], { maxBuffer: 256 * 1024 * 1024, windowsHide: true }, (e, out) => (e && !out ? fail(e) : ok(out))));
}

export function parseLines(out: string): LineEntry[] {
  const list: LineEntry[] = [];
  for (const l of out.split(/\r?\n/)) {
    const m = /^(\S.*?)\s+(\d+)\s+(0x[0-9a-f]+|0)(?:\s|$)/.exec(l);
    if (m && /\.(ino|cpp|c|h)$/i.test(m[1])) list.push({ file: m[1].split(/[\\/]/).pop()!, line: Number(m[2]), address: Number(m[3]) });
  }
  return list;
}

interface Die {
  id: number; tag: string; parent?: Die; kids: Die[]; own: boolean; version: number;
  name?: string; type?: number; size?: number; encoding?: number; spec?: number; low?: number; high?: number; ranges?: number; offset?: number; upper?: number; inline?: boolean; bits?: number; bitAt?: number; bitFrom?: number; declared?: boolean;
  location?: string; list?: number; base?: string; baseList?: number;
}
function parseDies(out: string): Map<number, Die> {
  const dies = new Map<number, Die>(), stack: Die[] = [];
  let die: Die | undefined, own = false, version = 2;
  for (const l of out.split(/\r?\n/)) {
    const v0 = /^\s+Version:\s+(\d+)/.exec(l);
    if (v0) { version = Number(v0[1]); continue; }
    const h = /^\s*<([0-9a-f]+)><([0-9a-f]+)>: Abbrev Number: \d+ \(DW_TAG_(\w+)\)/.exec(l);
    if (h) {
      const depth = parseInt(h[1], 16);
      stack.length = Math.min(stack.length, depth);
      die = { id: parseInt(h[2], 16), tag: h[3], parent: stack[depth - 1], kids: [], own, version };
      die.parent?.kids.push(die); stack[depth] = die; dies.set(die.id, die);
      continue;
    }
    const m = /^\s*<[0-9a-f]+>\s+DW_AT_(\w+)\s*:\s*(.*)$/.exec(l);
    if (!m || !die) continue;
    const v = m[2], ref = () => parseInt(/<0x([0-9a-f]+)>/.exec(v)?.[1] ?? '', 16), number = () => Number(v.split(/\s/)[0]);
    const place = () => (/location list/.test(v) ? { list: number() } : { text: /\((DW_OP_.*)\)\s*$/.exec(v)?.[1] });
    switch (m[1]) {
      case 'name': die.name = v.replace(/^\(indirect string, offset: 0x[0-9a-f]+\):\s*/, '').trim(); if (die.tag === 'compile_unit') own = die.own = /[\\/]sketch[\\/][^\\/]+\.(cpp|c)$/.test(die.name); break;
      case 'type': die.type = ref(); break;
      case 'byte_size': die.size = parseInt(v); break;
      case 'encoding': die.encoding = parseInt(v); break;
      case 'specification': case 'abstract_origin': die.spec = ref(); break;
      case 'low_pc': die.low = number(); break;
      case 'high_pc': die.high = number(); break;
      case 'ranges': die.ranges = number(); break;
      case 'upper_bound': die.upper = parseInt(v); break;
      case 'bit_size': die.bits = parseInt(v); break;
      case 'data_bit_offset': die.bitAt = parseInt(v); break;
      case 'bit_offset': die.bitFrom = parseInt(v); break;
      case 'declaration': case 'external': die.declared = true; break;
      case 'inline': die.inline = parseInt(v) !== 0; break;
      case 'data_member_location': die.offset = Number(/DW_OP_plus_uconst: (\d+)/.exec(v)?.[1] ?? number()); break;
      case 'location': { const p = place(); die.location = p.text; die.list = p.list; break; }
      case 'frame_base': { const p = place(); die.base = p.text; die.baseList = p.list; break; }
    }
  }
  return dies;
}

function typeOf(dies: Map<number, Die>, t: number | undefined, depth = 0): SimType | undefined {
  const d = t === undefined ? undefined : dies.get(t);
  if (!d || depth > 12) return undefined;
  const next = () => typeOf(dies, d.type, depth + 1);
  if (d.tag === 'base_type') return { type: d.encoding === 4 ? 'float' : d.encoding === 2 ? 'bool' : d.encoding === 5 || d.encoding === 6 ? 'int' : 'uint', size: d.size ?? 1, count: 1 };
  if (/pointer|reference/.test(d.tag)) return { type: 'pointer', size: 2, count: 1 };
  if (d.tag === 'enumeration_type') return { type: 'uint', size: d.size ?? 1, count: 1 };
  if (d.tag === 'array_type') { const e = next(); return e && { ...e, count: e.count * d.kids.filter((k) => k.tag === 'subrange_type').reduce((n, k) => n * ((k.upper ?? -1) + 1), 1) }; }
  if (/structure|class|union/.test(d.tag)) {
    const fields = d.kids.filter((k) => k.tag === 'member' && k.name && !k.name.startsWith('_vptr') && !k.declared).flatMap((k) => { // Static members are not part of the object.
      const f = typeOf(dies, k.type, depth + 1);
      if (!f) return [];
      if (k.bits === undefined) return [{ ...f, name: k.name!, offset: k.offset ?? 0 }];
      // DWARF 4 counts the bits from the start of the object, older versions from the top of the storage unit.
      const from = k.bitAt ?? (k.offset ?? 0) * 8 + (k.size ?? f.size) * 8 - (k.bitFrom ?? 0) - k.bits;
      return [{ ...f, name: k.name!, offset: from >> 3, bits: k.bits, shift: from & 7 }];
    });
    return fields.length && d.size ? { type: 'struct', size: d.size, count: 1, fields } : undefined;
  }
  return /typedef|const|volatile/.test(d.tag) ? next() : undefined;
}

/** Global variables with a fixed RAM address and a type the UI can show. */
function globalsOf(dies: Map<number, Die>): SimVar[] {
  const found = new Map<string, SimVar>();
  for (const d of dies.values()) {
    const address = d.tag === 'variable' ? parseInt(/^DW_OP_addr: ([0-9a-f]+)$/.exec(d.location ?? '')?.[1] ?? '', 16) : NaN;
    if (!(address >= 0x800000)) continue;
    const base = d.spec !== undefined ? dies.get(d.spec) : undefined, name = d.name ?? base?.name, type = typeOf(dies, d.type ?? base?.type);
    const inside = [d.parent, d.parent?.parent].find((x) => x?.tag === 'subprogram'), owner = inside && (inside.name ?? dies.get(inside.spec ?? -1)?.name);
    // Two functions can each have a static variable of the same name.
    const key = name && [...found.values()].some((x) => x.name === name && x.address !== address - 0x800000) ? `${name} (${owner ?? '0x' + (address - 0x800000).toString(16)})` : name;
    if (name && key && type && !name.startsWith('__')) found.set(key, { name: key, address: address - 0x800000, ...type, ...(d.own ? { own: true } : {}) });
  }
  return [...found.values()].sort((a, b) => a.name.localeCompare(b.name));
}
export const parseGlobals = (info: string) => globalsOf(parseDies(info));

/** Tables of "offset begin end [expression]"; entries up to "End of list" belong together. */
function parseTable(out: string): Map<number, SimPlace[]> {
  const lists = new Map<number, SimPlace[]>();
  let now: SimPlace[] | undefined;
  for (const l of out.split(/\r?\n/)) {
    const m = /^\s+([0-9a-f]{8}) (?:([0-9a-f]{8}) ([0-9a-f]{8})(?: \((.*)\))?|<End of list>)/.exec(l);
    if (!m) continue;
    if (!m[2]) { now = undefined; continue; }
    if (!now) lists.set(parseInt(m[1], 16), (now = []));
    now.push({ low: parseInt(m[2], 16), high: parseInt(m[3], 16), text: m[4] ?? '' });
  }
  return lists;
}

export function parseFunctions(info: string, loc: string, ranges: string): SimFunction[] {
  const dies = parseDies(info), places = parseTable(loc), blocks = parseTable(ranges), out: SimFunction[] = [];
  const whole = (text?: string): SimPlace[] => (text ? [{ low: 0, high: 0xffffff, text }] : []);
  const named = (d: Die, depth = 0): Die => (d.name || d.spec === undefined || depth > 4 ? d : named(dies.get(d.spec) ?? d, depth + 1));
  const typed = (d: Die, depth = 0): number | undefined => d.type ?? (d.spec === undefined || depth > 4 ? undefined : typed(dies.get(d.spec)!, depth + 1));
  const area = (d: Die): SimPlace[] => {
    if (d.ranges !== undefined) return blocks.get(d.ranges) ?? [];
    if (d.low === undefined || d.high === undefined) return [];
    return [{ low: d.low, high: d.version >= 4 ? d.low + d.high : d.high, text: '' }];
  };
  for (const f of dies.values()) {
    const body = f.tag === 'subprogram' ? area(f) : [];
    if (!body.length) continue;
    const locals: SimLocal[] = [];
    const walk = (d: Die, scope: SimPlace[]) => {
      for (const k of d.kids) {
        if (/^(variable|formal_parameter)$/.test(k.tag)) {
          const n = named(k), type = typeOf(dies, typed(k));
          if (!n.name || !type || /^DW_OP_addr: /.test(k.location ?? '')) continue;
          locals.push({ name: n.name, ...type, scope, places: k.list !== undefined ? places.get(k.list) ?? [] : whole(k.location) });
        } else if (/lexical_block|inlined_subroutine/.test(k.tag)) walk(k, area(k).length ? area(k) : scope);
      }
    };
    walk(f, body);
    out.push({ name: named(f).name ?? '?', low: body[0].low, high: Math.max(...body.map((b) => b.high)), frame: f.baseList !== undefined ? places.get(f.baseList) ?? [] : whole(f.base), locals });
  }
  return out;
}

export async function simDebugInfo(buildPath: string, props: Record<string, string>): Promise<SimInfo> {
  const f = fs.readdirSync(buildPath).find((x) => x.endsWith('.elf'));
  if (!f) throw new Error('NO_SYMBOL_TOOL');
  const elf = path.join(buildPath, f);
  const [lines, info, loc, ranges] = await Promise.all(['decodedline', 'info', 'loc', 'Ranges'].map((w) => objdump(elf, props, w).catch((e) => { if (w === 'loc' || w === 'Ranges') return ''; throw e; })));
  return { lines: parseLines(lines), globals: parseGlobals(info), functions: parseFunctions(info, loc, ranges) };
}
