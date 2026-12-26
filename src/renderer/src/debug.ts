import { create } from 'zustand';
import type { BreakPoint, ChipRegister, DebugState, DebugVar, LineEntry, SimFunction, SimVar } from '../../shared/api';
import { loadHex } from '../../shared/avr';
import { readVar, unwind, type SimFrame } from '../../shared/simvar';
import { cap, errorText, t } from './i18n';
import { canSimulate, simChip, onSimStop, running, setSimBreakpoints, simStep, startSim, stopSim, pauseSim, useSim } from './sim';
import { build, call, openFile, profile, toast, useStore } from './store';
import { stream } from './stream';

export type Point = BreakPoint;
/** One open peripheral, with the values of the stop before to mark what changed. */
export interface OpenChip { registers: ChipRegister[]; before: Record<string, number | undefined> }
interface Debug extends DebugState { mode: 'sim' | 'hardware'; points: Point[]; at?: Point; watches: { text: string; value?: string; error?: boolean }[]; external: string; log: string; /** Variables the program stops at when they change. */ changes: string[]; memory?: { where: string; address: number; bytes: Uint8Array; error?: string }; chips?: { name: string; group: string; description: string }[]; chip?: string; open?: OpenChip; globals?: DebugVar[]; others?: DebugVar[] }
export const useDebug = create<Debug>(() => ({ status: 'off', mode: 'hardware', points: [], watches: [], changes: [], external: '', log: '' }));
const set = useDebug.setState, get = useDebug.getState;
const nameOf = (f: string) => f.split(/[\\/]/).pop()!;

export function togglePoint(file: string, line: number) {
  set((s) => ({ points: s.points.some((p) => p.file === file && p.line === line) ? s.points.filter((p) => p.file !== file || p.line !== line) : [...s.points, { file, line }] }));
  void applyPoints();
}
/** Keeps markers on their lines while the text is edited. */
export function movePoints(file: string, lines: number[]) { set((s) => { const mine = s.points.filter((p) => p.file === file), seen = new Set<number>(); return { points: [...s.points.filter((p) => p.file !== file), ...lines.map((line, i) => ({ file, line, ...(lines.length === mine.length && mine[i].condition ? { condition: mine[i].condition } : {}) })).filter((p) => !seen.has(p.line) && seen.add(p.line))] }; }); }
export function setCondition(file: string, line: number, condition: string) { set((s) => ({ points: s.points.map((p) => (p.file === file && p.line === line ? { file, line, ...(condition.trim() ? { condition: condition.trim() } : {}) } : p)) })); void applyPoints(); }
export function stopOnChange(name: string, on: boolean) { const n = name.trim(); if (!n) return; set((s) => ({ changes: on ? [...new Set([...s.changes, n])] : s.changes.filter((x) => x !== n) })); void applyPoints(); }

let table: LineEntry[] = [], globals: SimVar[] = [], functions: SimFunction[] = [], stack: SimFrame[] = [], flash: Uint8Array = new Uint8Array(0);
const wordsOf = (e: LineEntry[]) => e.map((x) => x.address / 2);
/** One place per function: a short function can be built into several others. */
function placesOf(entries: LineEntry[]) {
  const first = new Map<number, number>();
  for (const e of entries) { const f = functions.find((x) => e.address >= x.low && e.address < x.high)?.low ?? -1; first.set(f, Math.min(first.get(f) ?? Infinity, e.address / 2)); }
  return [...first.values()];
}
function simPoints() {
  const out: number[] = [];
  for (const p of get().points) {
    // Optimised code can drop a line; stop at the next one that has code.
    const mine = table.filter((e) => e.file === nameOf(p.file) && e.line >= p.line);
    const line = Math.min(...mine.map((e) => e.line));
    if (line - p.line <= 10) out.push(...placesOf(mine.filter((e) => e.line === line)));
  }
  return out;
}
async function applyPoints() {
  if (get().status === 'off') return;
  if (get().mode === 'sim') setSimBreakpoints(simPoints());
  else await call('debug.breakpoints', get().points, get().changes).catch((e) => toast(errorText(e), true));
}

let attempt = 0;
export async function startDebug(mode: 'sim' | 'hardware') {
  if (get().status !== 'off') return;
  const mine = ++attempt, wanted = () => mine === attempt; // Stop was not pressed since.

  const { sketch, fqbn, port, programmer } = useStore.getState(), pinned = profile(); // The same for build and start.
  if (!sketch) return;
  set({ mode, log: '', reason: undefined });
  useStore.setState({ panel: 'debug' });
  if (mode === 'sim' && !canSimulate()) { toast(t('simOnly'), true); return; }
  const pico = mode === 'sim' && simChip()?.kind === 'pico';
  if (pico) { stopSim(); set({ mode: 'hardware' }); } // The normal debugger runs the simulated Pico.
  if (mode === 'sim' && !pico) {
    set({ status: 'starting' });
    try {
      const r = await build({ debug: true });
      if (!wanted()) return;
      if (!r?.ok) { set({ status: 'off' }); return; }
      const info = await call('debug.simInfo', { buildPath: r.buildPath, properties: r.properties });
      table = info.lines; globals = info.globals; functions = info.functions; stack = [];
      if (!wanted()) return;
      await startSim(r, simPoints(), wanted);
      if (!wanted()) return;
      if (running) flash = loadHex(running.hex, 262144).subarray(0, /2560/.test(running.chip.mcu) ? 262144 : 131072);
      set({ status: 'running' });
    } catch (e) { set({ status: 'off' }); toast(errorText(e), true); }
    return;
  }
  set({ status: 'starting' });
  const r = await build({ debug: true });
  if (!wanted()) return;
  if (!r?.ok) { set({ status: 'off' }); return; }
  if (pico) { stream.clear(); useSim.setState({ state: 'running', remote: true, pins: [], ms: 0 }); if (useStore.getState().bottom !== 'plotter') useStore.setState({ bottom: 'monitor' }); }
  try { await call('debug.start', { sketch, fqbn, profile: pinned, port, programmer, points: get().points, changes: get().changes, external: pico ? undefined : get().external.trim() || undefined, simulate: pico }); if (!wanted()) await call('debug.stop'); }
  catch (e) { set({ status: 'off' }); if (pico) stopSim(); toast(errorText(e), true); }
}
export async function stopDebug() {
  const starting = get().status === 'starting';
  attempt++;
  if (starting) { if (useStore.getState().busy === 'build') void call('build.cancel'); stopSim(); set({ status: 'off', at: undefined }); await call('debug.stop'); return; }
  if (get().mode === 'sim') { stopSim(); set({ status: 'off', at: undefined }); } else await call('debug.stop'); }
export async function debugCommand(c: 'continue' | 'pause' | 'next' | 'step' | 'finish') {
  if (get().mode === 'hardware') { await call('debug.command', c).catch((e) => toast(errorText(e), true)); return; }
  if (c === 'continue' || c === 'pause') pauseSim();
  else if (c === 'finish') { if (stack[1]) simStep([(stack[1].pc + 2) / 2], true); }
  else { const now = get().frames?.[0]; simStep(wordsOf(table.filter((e) => isProject(e.file) && !(now && e.file === now.file && e.line === now.line))), c !== 'step'); }
}
const isProject = (name: string) => { const find = (n: { name: string; children?: unknown[] }[]): boolean => n.some((x) => x.name === name || find((x.children ?? []) as { name: string }[])); return find(useStore.getState().tree); };

onSimStop((s) => {
  if (get().mode !== 'sim' || get().status === 'off') return;
  stack = unwind(functions, flash, { pc: s.pc * 2, sp: s.sp, memory: s.memory });
  // The line of an address is the last entry at or before it, inside the same function.
  const place = (pc: number) => { let best: LineEntry | undefined; const f = functions.find((x) => pc >= x.low && pc < x.high); for (const e of table) if (e.address <= pc && (!f || e.address >= f.low) && (!best || e.address > best.address || (e.address === best.address && isProject(e.file) && !isProject(best.file)))) best = e; return best; };
  const frames = (stack.length ? stack : [{ name: '?', pc: s.pc * 2, locals: [] }]).map((f, level) => { const e = place(f.pc); return { level, name: f.name, file: e?.file ?? '', line: e?.line ?? 0, address: '0x' + f.pc.toString(16) }; });
  const own = frames.find((f) => isProject(f.file));
  const regs: DebugVar[] = [{ name: 'PC', value: '0x' + (s.pc * 2).toString(16) }, { name: 'SP', value: '0x' + s.sp.toString(16) }, { name: 'SREG', value: '0b' + s.memory[0x5f].toString(2).padStart(8, '0') }, ...Array.from({ length: 32 }, (_, i) => ({ name: 'R' + i, value: '0x' + s.memory[i].toString(16).padStart(2, '0') }))];
  const show1 = (v: SimVar) => ({ name: v.name, value: readVar(v, s.memory) });
  set({ status: 'paused', variables: stack[own?.level ?? 0]?.locals, globals: globals.filter((v) => v.own).map(show1), others: globals.filter((v) => !v.own && v.address >= s.ramStart).map(show1), registers: [...regs, ...globals.filter((v) => v.address < s.ramStart).map(show1)], frames, frame: own?.level ?? 0 });
  if (own) void show(own.file, own.line);
});
useSim.subscribe((s, p) => { if (get().mode !== 'sim' || get().status === 'off' || s.state === p.state) return; if (s.state === 'running') set({ status: 'running', at: undefined }); if (s.state === 'off' && p.state !== 'off') set({ status: 'off', at: undefined }); });

/** Opens the user's own file for a name or path that comes from the debug information. */
async function show(file: string, line: number) {
  const name = nameOf(file).toLowerCase();
  const find = (n: { name: string; path: string; dir: boolean; children?: never[] }[]): string | undefined => { for (const x of n) { if (!x.dir && x.name.toLowerCase() === name) return x.path; const c = x.children && find(x.children); if (c) return c; } return undefined; };
  const own = find(useStore.getState().tree as never);
  const target = own ?? (/[\\/]/.test(file) ? file : undefined);
  if (!target) return;
  await openFile(target, line);
  set({ at: { file: useStore.getState().active ?? target, line } });
}
export async function selectFrame(level: number) {
  const f = get().frames?.find((x) => x.level === level);
  if (get().mode === 'hardware') set({ variables: await call('debug.frame', level), frame: level });
  else set({ variables: stack[level]?.locals, frame: level });
  if (f?.file) await show(f.file, f.line);
}
export async function refreshWatches() {
  const list = await Promise.all(get().watches.map(async (w) => {
    if (get().mode === 'sim') { const v = get().variables?.find((x) => x.name === w.text); return { text: w.text, value: v?.value ?? cap(t('notFound')), error: !v }; }
    try { return { text: w.text, value: await call('debug.evaluate', w.text) }; } catch (e) { return { text: w.text, value: errorText(e), error: true }; }
  }));
  set({ watches: list });
}
/** Gives a variable a new value; what is on the screen is read again. */
export async function assign(name: string, value: string) {
  try { set({ variables: await call('debug.assign', name, value, get().frame ?? 0) }); await refreshChip(); } catch (e) { toast(errorText(e), true); }
}
export async function showMemory(where: string) {
  if (!where.trim()) { set({ memory: undefined }); return; }
  try { set({ memory: { where: where.trim(), ...(await call('debug.memory', where, 256)) } }); } catch (e) { set({ memory: { where: where.trim(), address: 0, bytes: new Uint8Array(), error: errorText(e) } }); }
}
export async function openChip(name?: string, force?: string) {
  if (!name) { set({ chip: undefined, open: undefined }); return; }
  const old = get().chip === name ? get().open : undefined;
  try { const registers = await call('debug.peripheral', name, force); set({ chip: name, open: { registers, before: old && !force ? Object.fromEntries(old.registers.map((r) => [r.name, r.value])) : old?.before ?? {} } }); } catch (e) { toast(errorText(e), true); }
}
/** What is open is read again at every stop, one after the other: the probe can only do one thing at a time. */
async function refreshChip() {
  await refreshWatches(); const { memory, chip } = get();
  if (memory) await showMemory(memory.where);
  if (chip) await openChip(chip);
}
export function addWatch(text: string) { if (!text.trim() || get().watches.some((w) => w.text === text.trim())) return; set((s) => ({ watches: [...s.watches, { text: text.trim() }] })); if (get().status === 'paused') void refreshWatches(); }
export function removeWatch(text: string) { set((s) => ({ watches: s.watches.filter((w) => w.text !== text) })); }

window.ide.on('debug.serial', (data) => stream.add([{ time: Date.now(), data }]));
window.ide.on('debug.log', (l) => set((s) => ({ log: (s.log + l).slice(-60000) })));
window.ide.on('debug.state', (s) => {
  if (get().mode !== 'hardware') return;
  set({ ...s, ...(s.status === 'paused' ? {} : { at: undefined }) });
  if (useSim.getState().remote) { if (s.status === 'off') { useSim.setState({ remote: false }); stopSim(); } else useSim.setState({ state: s.status === 'paused' ? 'paused' : 'running' }); }
  if (s.status === 'off' && s.reason) toast(errorText(s.reason), true);
  if (s.status === 'paused') { const f = s.frames?.find((x) => x.file && x.line); if (f) void show(f.file, f.line); void refreshChip(); if (!get().chips) void call('debug.peripherals').then((chips) => set({ chips })); }
  if (s.status === 'off') set({ chips: undefined, chip: undefined, open: undefined, memory: undefined, change: undefined }); else if (s.status === 'running') set({ change: undefined });
});
