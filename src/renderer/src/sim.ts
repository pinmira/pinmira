import { create } from 'zustand';
import type { CompileResult } from '../../shared/api';
import type { Pin, PinUse } from '../../shared/pins';
import { chipFor, type ChipId, type PinView } from '../../shared/chip';
import type { TestResult } from '../../shared/testparser';
import { traceback } from '../../shared/python';
import { t } from './i18n';
import { showError } from './python';
import type { FromSim, ToSim } from './sim.worker';
import SimWorker from './sim.worker?worker';
import { baseFqbn, build, call, guard, saveAll, toast, useStore } from './store';
import { stream } from './stream';

export interface TestRun { name: string; state: 'waiting' | 'building' | 'running' | 'done' | 'error'; error?: string; file?: string; results: TestResult[]; ms?: number; output?: string }
interface Sim {
  state: 'off' | 'running' | 'paused'; ms: number; speed: number; wanted: number; pins: PinView[]; volts: number[]; analog: { names: string[]; volts: number }; inputs: Record<number, boolean>; /** Wires between two pins of the simulated board. */ wires: [number, number][]; /** The simulated EEPROM holds something. */ eeprom: boolean;
  /** The chip runs in the main process, under the debugger. */
  remote: boolean;
  tests: string[]; runs: Record<string, TestRun>; testing: boolean; map: { pins: Pin[]; uses: PinUse[] };
}
/** The EEPROM of the simulated board keeps its content as long as the project is open, as a real one does. */
let kept: { project: string; data?: Uint8Array } = { project: '' };
export const useSim = create<Sim>(() => ({ state: 'off', ms: 0, speed: 0, wanted: 1, pins: [], volts: [], analog: { names: [], volts: 5 }, inputs: {}, wires: [], eeprom: false, remote: false, tests: [], runs: {}, testing: false, map: { pins: [], uses: [] } }));
const set = useSim.setState, get = useSim.getState;

let worker: Worker | undefined;
/** The program that runs now, for reading the call stack. */
export let running: { chip: ChipId; hex: string } | undefined;
const post = (m: ToSim) => worker?.postMessage(m);
export const simChip = () => chipFor(useStore.getState().details?.properties);
export const canSimulate = () => !!simChip() || useStore.getState().python;

type Stopped = Extract<FromSim, { type: 'stopped' }>;
let stopListener: (s: Stopped) => void = () => {};
export const onSimStop = (f: (s: Stopped) => void) => { stopListener = f; };
export const setSimBreakpoints = (addresses: number[]) => post({ type: 'breakpoints', addresses });
export const simStep = (addresses: number[], over: boolean) => post({ type: 'step', addresses, over });

export async function startSim(ready?: CompileResult, points: number[] = [], wanted = () => true) {
  if (useStore.getState().python) return startPython();
  const project = useStore.getState().sketch;
  const chip = simChip();
  if (!chip) { toast(t('simOnly'), true); return; }
  const r = ready ?? await build();
  if (!r?.ok) return;
  const program = await guard(() => call('build.program', r.buildPath, chip.kind === 'pico' ? 'uf2' : 'hex'));
  if (!program) return;
  const rom = chip.kind === 'pico' ? await guard(() => call('sim.rom')) : undefined;
  if (chip.kind === 'pico' && !rom) return;
  // The second core is not simulated, and the program of the first one waits for it.
  if (chip.kind === 'pico' && project && (await call('fs.search', project, '\\b(setup1|loop1|multicore_launch_core1)\\s*\\(', { regex: true, matchCase: true }).catch(() => [])).length) { toast(t('simOneCore'), true); return; }
  if (!wanted() || useStore.getState().sketch !== project) return;
  running = typeof program === 'string' ? { chip, hex: program } : undefined;
  begin();
  stream.clear(); stream.simulated = true;
  post({ type: 'speed', value: get().wanted });
  if (kept.project !== project) kept = { project: project ?? '' };
  post({ type: 'start', chip, program, rom, points, eeprom: kept.data });
  outside();
}
/** The world around the chip: buttons, voltages and wires as they are on the screen. */
function outside() {
  for (const [pin, level] of Object.entries(get().inputs)) post({ type: 'pin', pin: Number(pin), level });
  if (get().wires.length) post({ type: 'wires', list: get().wires });
  if (useStore.getState().bottom !== 'plotter') useStore.setState({ bottom: 'monitor' });
}
/** MicroPython always runs on the simulated Pico, whatever board is selected. */
async function startPython() {
  const project = useStore.getState().sketch; if (!project || !(await saveAll())) return;
  const [program, rom, files] = await Promise.all([call('py.program'), call('sim.rom'), call('py.project', project)]); if (useStore.getState().sketch !== project) return;
  if (!files.some((f) => f.path === 'main.py')) { toast(t('pyNoMain'), true); return; }
  running = undefined; useStore.setState({ diagnostics: [] }); begin(); stream.clear(); stream.simulated = true; post({ type: 'speed', value: get().wanted }); set({ state: 'running' });
  post({ type: 'python', program, rom, files }); outside();
}
function begin() {
  worker?.terminate();
  worker = new SimWorker();
  worker.onmessage = (e: MessageEvent<FromSim>) => {
    const m = e.data;
    if (m.type === 'state') set({ ms: m.ms, speed: m.speed, pins: m.pins });
    else if (m.type === 'analog') {
      set((s) => ({ analog: { names: m.names, volts: m.volts }, volts: m.names.map((_, i) => Math.min(s.volts[i] ?? 0, m.volts)) }));
      get().volts.forEach((volts, channel) => post({ type: 'analog', channel, volts }));
    } else if (m.type === 'serial') stream.add([{ time: Date.now(), data: m.data }]);
    else if (m.type === 'other') useStore.setState((s) => ({ output: [...s.output, { text: `Serial${m.port}: ${m.text}\n`, error: false }].slice(-5000) }));
    else if (m.type === 'running') set({ state: 'running' });
    else if (m.type === 'eeprom') { kept.data = m.data; set({ eeprom: true }); }
    else if (m.type === 'stopped') { set({ state: 'paused' }); stopListener(m); }
    else if (m.type === 'ended') { if (m.error.trim()) { stream.add([{ time: Date.now(), data: new TextEncoder().encode(m.error) }]); showError(traceback(m.error, (f) => f !== '<stdin>')); } }
    else if (m.type === 'error') { toast(m.message, true); stopSim(); }
  };
}
export function stopSim() {
  const { remote } = get();
  worker?.terminate(); worker = undefined; stream.simulated = false; set({ state: 'off', pins: [], ms: 0, speed: 0, remote: false });
  if (remote) void call('debug.stop');
}
export const pauseSim = () => { if (get().remote) void call('debug.command', get().state === 'running' ? 'pause' : 'continue'); else post(get().state === 'running' ? { type: 'pause' } : { type: 'resume' }); };
export function setSpeed(value: number) { set({ wanted: value }); post({ type: 'speed', value }); }
export function setInput(pin: number, level: boolean) { set((s) => ({ inputs: { ...s.inputs, [pin]: level } })); post({ type: 'pin', pin, level }); }
export function setVolts(channel: number, volts: number) { set((s) => ({ volts: s.volts.map((v, i) => (i === channel ? volts : v)) })); post({ type: 'analog', channel, volts }); }
export function clearEeprom() { kept = { project: '' }; set({ eeprom: false }); }
export function setWires(wires: [number, number][]) { set({ wires }); post({ type: 'wires', list: wires }); }
export const sendToSim = (data: Uint8Array) => (get().remote ? void call('debug.send', data) : post({ type: 'serial', data }));

// ---- pin map ---------------------------------------------------------------
export async function loadPins() {
  const { fqbn, sketch, engine } = useStore.getState();
  if (!fqbn || engine.status !== 'ready') { set({ map: { pins: [], uses: [] } }); return; }
  try { set({ map: await call('pins.get', fqbn, sketch) }); } catch { set({ map: { pins: [], uses: [] } }); }
}
let timer: ReturnType<typeof setTimeout>;
useStore.subscribe((s, p) => { if (s.fqbn !== p.fqbn || s.details !== p.details || s.tree !== p.tree || s.sketch !== p.sketch) { clearTimeout(timer); timer = setTimeout(() => { void loadPins(); void loadTests(); }, 250); } if (s.sketch !== p.sketch || baseFqbn(s.fqbn) !== baseFqbn(p.fqbn)) { stopSim(); set({ inputs: {}, ...(s.sketch !== p.sketch ? { runs: {} } : {}) }); } });

// ---- unit tests ------------------------------------------------------------
export async function loadTests() { const s = useStore.getState().sketch; set({ tests: s ? await call('tests.list', s).catch(() => []) : [] }); }
export async function runTests(names: string[]) {
  const sketch = useStore.getState().sketch;
  if (!sketch || get().testing || !names.length) return;
  const put = (name: string, r: Partial<TestRun>) => useStore.getState().sketch === sketch && set((s) => ({ runs: { ...s.runs, [name]: { ...(s.runs[name] ?? { name, state: 'waiting', results: [] }), ...r } } }));
  set({ testing: true });
  for (const n of names) put(n, { state: 'waiting', results: [], error: undefined, output: undefined });
  for (const n of names) {
    if (useStore.getState().sketch !== sketch) break; // Results would show up in another project.
    put(n, { state: 'building' });
    try {
      const b = await call('tests.build', sketch, n);
      if (!b.ok || !b.hex) {
        useStore.setState({ diagnostics: b.diagnostics });
        put(n, { state: 'error', error: b.diagnostics.find((d) => /error/i.test(d.severity))?.message ?? b.error, file: b.file });
        continue;
      }
      put(n, { state: 'running', file: b.file });
      const r = await new Promise<Extract<FromSim, { type: 'tests' }>>((ok, fail) => {
        const w = new SimWorker(), stop = setTimeout(() => { w.terminate(); fail(new Error(t('testTimeout'))); }, 60000);
        w.onmessage = (e: MessageEvent<FromSim>) => { clearTimeout(stop); w.terminate(); if (e.data.type === 'tests') ok(e.data); else fail(new Error(e.data.type === 'error' ? e.data.message : e.data.type)); };
        w.postMessage({ type: 'test', hex: b.hex!, limit: 60000 } satisfies ToSim);
      });
      put(n, { state: r.finished ? 'done' : 'error', error: r.finished ? undefined : t('testUnfinished'), results: r.results, ms: r.ms, output: r.output });
    } catch (e) { put(n, { state: 'error', error: e instanceof Error ? e.message : String(e) }); }
  }
  set({ testing: false });
}
