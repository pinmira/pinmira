// Reads variables and the call stack from the memory of the simulated AVR chip.
import type { DebugVar, SimFunction, SimPlace, SimType, SimVar } from './api';

/** Shows a value stored at an address (little-endian). */
export function readValue(t: SimType, address: number, memory: Uint8Array): string {
  const d = new DataView(memory.buffer, memory.byteOffset, memory.byteLength);
  const one = (a: number): string => {
    if (a < 0 || a + t.size > memory.length) return '?';
    if (t.type === 'struct') return `{${t.fields!.slice(0, 16).map((f) => `${f.name} = ${readValue(f, a + f.offset, memory)}`).join(', ')}}`;
    if (t.type === 'float') return String(+d.getFloat32(a, true).toPrecision(7));
    if (t.type === 'bool' && !t.bits) return memory[a] ? 'true' : 'false';
    let n = 0n;
    for (let i = t.size - 1; i >= 0; i--) n = (n << 8n) | BigInt(memory[a + i]);
    if (t.bits) { n = (n >> BigInt(t.shift ?? 0)) & ((1n << BigInt(t.bits)) - 1n); if (t.type === 'int') n = BigInt.asIntN(t.bits, n); return t.type === 'bool' ? String(!!n) : n.toString(); }
    if (t.type === 'pointer') return '0x' + n.toString(16).padStart(4, '0');
    if (t.type === 'int') n = BigInt.asIntN(t.size * 8, n);
    return n.toString();
  };
  if (t.count === 1) return one(address);
  const n = Math.min(t.count, 32);
  return `[${Array.from({ length: n }, (_, i) => one(address + i * t.size)).join(', ')}${t.count > n ? ', …' : ''}]`;
}
export const readVar = (v: SimVar, memory: Uint8Array) => readValue(v, v.address, memory);

const covers = (list: SimPlace[], pc: number) => list.find((p) => pc >= p.low && pc < p.high);
/** Runs a DWARF expression. The result is an address, a list of bytes, or a plain number. */
function evaluate(text: string, at: { memory: Uint8Array; sp: number; frame: number }): { address: number } | { bytes: number[] } | { number: number } | undefined {
  const stack: number[] = [], bytes: number[] = [], { memory } = at;
  const word = (r: number) => (r === 32 ? at.sp : memory[r] | (memory[r + 1] << 8));
  let register = -1, value = false;
  for (const step of text.split('; ')) {
    const m = /^DW_OP_(\w+?)(\d+)?(?: \(r\d+\))?(?::\s*(.*))?$/.exec(step);
    if (!m) return undefined;
    const [, op, n, arg = ''] = m, last = Number(arg.split(' ').at(-1));
    if (op === 'reg') register = Number(n);
    else if (op === 'piece') {
      // Values that need several registers are listed byte by byte.
      for (let i = 0; i < last; i++) { if (register >= 0) bytes.push(memory[register + i]); else if (stack.length) bytes.push(memory[stack.at(-1)! + i]); else return undefined; }
      register = -1; stack.pop();
    } else if (op === 'fbreg') stack.push(at.frame + last);
    else if (op === 'breg') stack.push(word(Number(n)) + last);
    else if (op === 'bregx') stack.push(word(parseInt(arg)) + last);
    else if (op === 'addr') { const a = parseInt(arg, 16); if (a < 0x800000) return undefined; stack.push(a - 0x800000); }
    else if (op === 'lit') stack.push(Number(n));
    else if (/^const/.test(op)) stack.push(last);
    else if (op === 'plus_uconst') stack.push((stack.pop() ?? 0) + last);
    else if (op === 'stack_value') value = true;
    else if (op === 'neg') stack.push(-(stack.pop() ?? 0));
    else if (/^(plus|minus|mul|and|or|shl)$/.test(op) && stack.length > 1) { const b = stack.pop()!, a = stack.pop()!; stack.push(op === 'plus' ? a + b : op === 'minus' ? a - b : op === 'mul' ? a * b : op === 'and' ? a & b : op === 'or' ? a | b : a << b); }
    else return undefined;
  }
  if (bytes.length) return { bytes };
  if (register >= 0) return { address: register }; // Registers are the first 32 bytes of the memory.
  if (!stack.length) return undefined;
  return value ? { number: stack.at(-1)! } : { address: stack.at(-1)! };
}

export interface SimFrame { name: string; /** Byte address of the current instruction. */ pc: number; locals: DebugVar[] }
/**
 * The call stack from the frame information. The caller's registers are taken from the pushes at
 * the start of each function, so its variables have the right values too.
 */
export function unwind(functions: SimFunction[], flash: Uint8Array, start: { pc: number; sp: number; memory: Uint8Array }): SimFrame[] {
  const out: SimFrame[] = [], wide = flash.length > 0x20000 ? 3 : 2;
  let { pc, sp } = start, memory = start.memory;
  for (let level = 0; level < 30; level++) {
    // A return address points behind the call, which may already be another function or block.
    const look = level ? pc - 2 : pc, f = functions.find((x) => look >= x.low && look < x.high);
    if (!f) break;
    const base = covers(f.frame, look), at = base && evaluate(base.text, { memory, sp, frame: 0 }), cfa = at && 'address' in at ? at.address : undefined;
    const seen = new Set<string>(), locals: DebugVar[] = [];
    for (const v of [...f.locals].reverse()) { // Inner blocks come last and hide outer names.
      if (!covers(v.scope, look) || seen.has(v.name)) continue;
      seen.add(v.name);
      const place = covers(v.places, look), r = place && evaluate(place.text, { memory, sp, frame: cfa ?? 0 });
      let value = '<optimized out>';
      if (r && 'address' in r) value = readValue(v, r.address, memory);
      else if (r && 'bytes' in r) value = r.bytes.length >= v.size * v.count ? readValue(v, 0, Uint8Array.from(r.bytes)) : value;
      else if (r && v.count === 1 && v.type !== 'struct') value = v.type === 'bool' ? String(!!r.number) : v.type === 'int' ? BigInt.asIntN(v.size * 8, BigInt(Math.trunc(r.number))).toString() : v.type === 'float' ? '<optimized out>' : BigInt.asUintN(v.size * 8, BigInt(Math.trunc(r.number))).toString();
      locals.unshift({ name: v.name, value });
    }
    out.push({ name: f.name, pc: look, locals });
    if (cfa === undefined || cfa >= memory.length || f.name === 'main') break;
    let back = 0;
    for (let i = wide - 1; i >= 0; i--) back = (back << 8) | memory[cfa - i];
    const before = memory.slice();
    for (let a = f.low, k = 0; a < look; a += 2, k++) { const w = flash[a] | (flash[a + 1] << 8); if ((w & 0xfe0f) !== 0x920f) break; before[(w >> 4) & 31] = memory[cfa - wide - k]; }
    memory = before; sp = cfa; pc = back * 2;
    if (!back) break;
  }
  return out;
}
