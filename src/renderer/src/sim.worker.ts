import { Avr } from '../../shared/avr';
import type { Chip, ChipId, PinView } from '../../shared/chip';
import { Pico } from '../../shared/pico';
import { Repl } from '../../shared/python';
import { TestParser, type TestResult } from '../../shared/testparser';

export type ToSim =
  | { type: 'python'; program: Uint8Array; rom: Uint8Array; files: { path: string; data: Uint8Array }[]; /** Runs this text instead of main.py. */ text?: string }
  | { type: 'start'; chip: ChipId; program: string | Uint8Array; rom?: Uint8Array; points: number[]; /** Content of the EEPROM from the last run. */ eeprom?: Uint8Array } | { type: 'pause' } | { type: 'resume' } | { type: 'speed'; value: number }
  | { type: 'pin'; pin: number; level: boolean } | { type: 'analog'; channel: number; volts: number } | { type: 'wires'; list: [number, number][] } | { type: 'serial'; data: Uint8Array }
  | { type: 'breakpoints'; addresses: number[] } | { type: 'step'; addresses: number[]; over: boolean } | { type: 'test'; hex: string; limit: number };
export type FromSim =
  | { type: 'state'; ms: number; speed: number; pins: PinView[] } | { type: 'analog'; names: string[]; volts: number } | { type: 'serial'; data: Uint8Array } | { type: 'other'; port: number; text: string }
  | { type: 'stopped'; pc: number; sp: number; ramStart: number; memory: Uint8Array; ms: number } | { type: 'running' } | { type: 'eeprom'; data: Uint8Array }
  | { type: 'tests'; results: TestResult[]; finished: boolean; ms: number; output: string } | { type: 'ended'; error: string } | { type: 'error'; message: string };

const post = (m: FromSim) => (self as unknown as Worker).postMessage(m);
let chip: Chip | undefined, avr: Avr | undefined, timer: ReturnType<typeof setInterval> | undefined, speed = 1, bytes: number[] = [], last = 0, shown = 0, shownMs = 0, debt = 0;

function flush() { if (bytes.length) { post({ type: 'serial', data: Uint8Array.from(bytes) }); bytes = []; } }
function show(now: number) {
  if (!chip) return;
  post({ type: 'state', ms: chip.ms, speed: now > shown ? (chip.ms - shownMs) / (now - shown) : 0, pins: chip.pins() });
  shown = now; shownMs = chip.ms;
  const kept = avr?.eepromChange(); if (kept) post({ type: 'eeprom', data: kept });
}
function halt() { clearInterval(timer); timer = undefined; }
function stopped() {
  halt(); flush(); show(performance.now());
  post({ type: 'stopped', pc: avr?.cpu.pc ?? -1, sp: avr?.cpu.SP ?? 0, ramStart: avr?.ramStart ?? 0, memory: avr?.cpu.data.slice() ?? new Uint8Array(0), ms: chip?.ms ?? 0 });
}
function go() {
  if (!chip || timer) return;
  last = performance.now(); debt = 0; post({ type: 'running' });
  timer = setInterval(() => {
    const now = performance.now();
    // If the computer cannot keep up, simulated time runs slower instead of piling up.
    debt = Math.min(debt + (now - last) * speed, 100); last = now;
    const before = chip!.ms;
    const why = chip!.run(debt, { budget: 14 });
    debt -= chip!.ms - before;
    if (why === 'breakpoint') { stopped(); return; }
    flush();
    if (now - shown > 60) show(now);
  }, 16);
}

/** Starts MicroPython on the simulated Pico, puts the files into its flash and runs main.py. */
async function python(m: Extract<ToSim, { type: 'python' }>) {
  const p = new Pico(m.program, m.rom); chip = p; bytes = []; post({ type: 'analog', ...p.analog });
  // Getting ready takes as long as the computer needs; the program itself then runs in real time.
  let ready = false; const r = new Repl({ write: (d) => p.send(d), pause: (ms) => (ready ? new Promise((ok) => setTimeout(ok, ms)) : void p.run(ms)), now: () => p.ms });
  p.onSerial = (b) => r.feed([b]); p.run(1200); await r.enter();
  for (const f of m.files) await r.put(f.path, f.data);
  // Main and boot have the names a real board shows in its error reports.
  const has = (n: string) => m.files.some((f) => f.path === n), code = m.text ?? [...(has('boot.py') ? ["execfile('boot.py')"] : []), "execfile('main.py')"].join('\n');
  ready = true; shown = performance.now(); shownMs = p.ms; go();
  const e = await r.exec(code, { ms: 0, out: (d) => { bytes.push(...d); } }); if (chip !== p) return;
  p.onSerial = (b) => { bytes.push(b); }; await r.leave(); post({ type: 'ended', error: e.error });
}

self.onmessage = (e: MessageEvent<ToSim>) => {
  const m = e.data;
  try {
    if (m.type === 'start') {
      halt();
      if (typeof m.program === 'string') { chip = avr = new Avr(m.program, m.chip); avr.breakpoints = new Set(m.points); if (m.eeprom) avr.loadEeprom(m.eeprom); } else { chip = new Pico(m.program, m.rom!); avr = undefined; }
      post({ type: 'analog', ...chip.analog });
      if (avr) { const rest: Record<number, number[]> = {}; avr.onOther = (port, b) => { const l = (rest[port] ??= []); if (b !== 10 && l.length < 500) { if (b !== 13) l.push(b); return; } post({ type: 'other', port, text: new TextDecoder().decode(Uint8Array.from(l)) }); rest[port] = []; }; }
      chip.onSerial = (b) => { bytes.push(b); }; bytes = []; shown = performance.now(); shownMs = 0; go();
    } else if (m.type === 'python') { halt(); avr = undefined; void python(m).catch((err) => { halt(); post({ type: 'error', message: err instanceof Error ? err.message : String(err) }); });
    } else if (m.type === 'pause') { if (timer) stopped(); }
    else if (m.type === 'resume') { avr?.step(); go(); }
    else if (m.type === 'speed') speed = m.value;
    else if (m.type === 'pin') chip?.setPin(m.pin, m.level);
    else if (m.type === 'analog') chip?.setAnalog(m.channel, m.volts);
    else if (m.type === 'wires') chip?.setWires(m.list);
    else if (m.type === 'serial') chip?.send(m.data);
    else if (m.type === 'breakpoints') { if (avr) avr.breakpoints = new Set(m.addresses); }
    else if (m.type === 'step') {
      if (!avr || timer) return;
      // Run to the next address that starts a source line; "over" ignores deeper calls and interrupts.
      // Calls are counted, because the stack pointer also moves when a function saves registers.
      const lines = new Set(m.addresses), start = avr.cpu.pc, end = performance.now() + 3000;
      let n = 0, depth = 0;
      do { depth += avr.step(); } while (!((lines.has(avr.cpu.pc) && avr.cpu.pc !== start && (!m.over || depth <= 0)) || avr.breakpoints.has(avr.cpu.pc)) && ((++n & 0xffff) !== 0 || performance.now() < end));
      stopped();
    } else if (m.type === 'test') {
      const t = new Avr(m.hex), p = new TestParser();
      let line: number[] = [], output = '';
      const decoder = new TextDecoder();
      t.onSerial = (b) => { if (b !== 10) { line.push(b); return; } const s = decoder.decode(Uint8Array.from(line)).replace(/\r$/, ''); line = []; output += s + '\n'; p.line(s); };
      t.run(m.limit, { done: () => p.finished });
      post({ type: 'tests', results: p.results, finished: p.finished, ms: t.ms, output });
    }
  } catch (err) { halt(); post({ type: 'error', message: err instanceof Error ? err.message : String(err) }); }
};
