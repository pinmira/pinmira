// RP2040 (Raspberry Pi Pico) on top of rp2040js. Serial is the USB port or UART0, as on the board.
// Only the first core is simulated.
import { GPIOPinState, RP2040, Simulator, USBCDC } from 'rp2040js';
import { ends, PICO_PINS, type Chip, type PinView, type Stop } from './chip';

const FLASH = 0x10000000;
/** Copies a UF2 file into the simulated flash. */
export function loadUf2(d: Uint8Array, chip: RP2040) {
  const v = new DataView(d.buffer, d.byteOffset, d.byteLength);
  let blocks = 0;
  for (let i = 0; i + 512 <= d.length; i += 512) {
    if (v.getUint32(i, true) !== 0x0a324655 || v.getUint32(i + 4, true) !== 0x9e5d5157) throw new Error('Not a UF2 file');
    const address = v.getUint32(i + 12, true), n = v.getUint32(i + 16, true);
    if (address < FLASH || address + n > FLASH + chip.flash.length) continue;
    chip.flash.set(d.subarray(i + 32, i + 32 + n), address - FLASH); blocks++;
  }
  if (!blocks) throw new Error('The UF2 file has no program for this chip');
}

const ERASE = 0xe1, PROGRAM = 0xe2;
/** Puts a mark at the start of "RE" (erase flash) and "RP" (write flash) that calls the simulator, and a return behind it. */
function writable(rom: Uint8Array) {
  const d = rom.slice(), v = new DataView(d.buffer);
  for (let t = v.getUint16(0x14, true); v.getUint16(t, true); t += 4) {
    const name = String.fromCharCode(d[t], d[t + 1]), at = v.getUint16(t + 2, true) & ~1;
    if (name === 'RE' || name === 'RP') { v.setUint16(at, 0xbe00 | (name === 'RE' ? ERASE : PROGRAM), true); v.setUint16(at + 2, 0x4770, true); }
  }
  return d;
}

const PINS = PICO_PINS;
const dogOf = (chip: RP2040) => chip.peripherals[0x40058] as unknown as { onWatchdogTrigger: () => void; alarm: { enable: boolean }; timer: { enable: boolean }; reason: number; scratchData: Uint32Array };
const rawOf = (chip: RP2040, pin: number) => (chip.gpio[pin] as unknown as { rawInputValue: boolean }).rawInputValue;

export class Pico implements Chip {
  sim = new Simulator();
  readonly analog = { names: ['A0', 'A1', 'A2'], volts: 3.3 };
  onSerial: (byte: number) => void = () => {};
  private usb!: USBCDC;
  /** Set by the debugger; the chip stands still. */
  halted = false;
  private high = new Float64Array(PINS.length);
  private since = new Float64Array(PINS.length);
  private frame = 0;
  private driven = new Set<number>();
  private volts: number[] = [];
  private rom: Uint32Array;
  /** The program asked for a restart, or its watchdog ran out. Done between two instructions. */
  private restart = false;
  private work = new Float64Array(8);

  /** `rom` is the 16 KB start-up code of the chip. */
  constructor(uf2: Uint8Array, rom: Uint8Array) { this.rom = new Uint32Array(writable(rom).buffer); this.power(); loadUf2(uf2, this.sim.rp2040); this.sim.rp2040.core.PC = FLASH; }
  /** Connects a chip as it is after switching on. */
  private power() {
    const chip = this.sim.rp2040, quiet = () => {};
    chip.logger = { debug: quiet, info: quiet, warn: quiet, error: quiet };
    chip.loadBootrom(this.rom);
    chip.onBreak = (code) => { this.flashCall(code); };
    this.usb = new USBCDC(chip.usbCtrl);
    this.usb.onSerialData = (d) => { for (const b of d) this.onSerial(b); };
    chip.uart[0].onByte = (b) => this.onSerial(b);
    // The library reports "ready to send" again as soon as a program has dealt with it, so a program that uses this interrupt never got on. It belongs to a byte that was sent.
    for (const u of chip.uart) {
      const x = u as unknown as { interruptStatus: number; interruptMask: number; irq: number; checkInterrupts(): void; writeUint32(offset: number, value: number): void }, write = x.writeUint32.bind(u);
      x.checkInterrupts = () => chip.setInterrupt(x.irq, !!(x.interruptStatus & x.interruptMask));
      x.writeUint32 = (offset, value) => { write(offset, value); if (!offset) { x.interruptStatus |= 32; x.checkInterrupts(); } };
    }
    for (const p of chip.pio) p.run = () => {}; // Its machines run in the time of the simulator, see run().
    const dog = dogOf(chip); dog.onWatchdogTrigger = () => { this.restart = true; dog.alarm.enable = false; dog.timer.enable = false; }; // Otherwise it goes off for ever at the same moment.
    PINS.forEach((pin, i) => chip.gpio[pin].addListener((now, before) => {
      if (before === GPIOPinState.High) this.high[i] += this.nanos - this.since[i];
      if (now !== before) this.since[i] = this.nanos;
      // Reading an output gives the level it drives, as on the real chip.
      if (now === GPIOPinState.High || now === GPIOPinState.Low) this.feed(pin, now === GPIOPinState.High);
      // An open input follows its pull resistor.
      if (!this.driven.has(pin) && now >= GPIOPinState.Input) this.feed(pin, now === GPIOPinState.InputPullUp);
      if (this.wired[i]) this.carry(i);
    }));
  }
  /** Starts the chip again. Flash, buttons, voltages and wires stay; the program can read why it was restarted. */
  private reboot() {
    const old = this.sim.rp2040, levels = [...this.driven].map((pin) => [pin, rawOf(old, pin)] as const), dog = dogOf(old);
    PINS.forEach((pin, i) => { if (old.gpio[pin].value === GPIOPinState.High) this.high[i] += this.nanos - this.since[i]; this.since[i] = this.nanos; });
    this.restart = false; this.base = this.nanos; this.sim = new Simulator(); this.power(); // The clock of the chip starts at 0 again, ours goes on.
    const chip = this.sim.rp2040, next = dogOf(chip); chip.flash.set(old.flash); next.reason = dog.reason; next.scratchData.set(dog.scratchData);
    for (const [pin, level] of levels) this.feed(pin, level); this.volts.forEach((v, channel) => this.setAnalog(channel, v)); this.work.fill(0); this.waiting = []; chip.core.PC = FLASH;
  }
  /** Only a change is passed on: the same level again would look like an edge to the program. */
  private feed(pin: number, level: boolean) { const chip = this.sim.rp2040; if (chip.gpio[pin] && rawOf(chip, pin) !== level) chip.gpio[pin].setInputValue(level); }
  /** The two start-up code functions that change the flash. The simulated flash chip knows no commands, so the work is done here. */
  flashCall(code: number): boolean {
    if (code !== ERASE && code !== PROGRAM) return false;
    const { rp2040 } = this.sim, [at, b, count] = rp2040.core.registers, { flash } = rp2040;
    if (code === ERASE) { if (at + b <= flash.length) flash.fill(0xff, at, at + b); } else for (let i = 0; i < count && at + i < flash.length; i++) flash[at + i] &= rp2040.readUint8(b + i); // Writing only clears bits.
    return true;
  }
  /** Time before the last restart. */
  private base = 0;
  private get nanos() { return this.base + this.sim.clock.nanos; }
  get ms() { return this.nanos / 1e6; }
  setPin(pin: number, level: boolean) { this.driven.add(PINS[pin]); this.feed(PINS[pin], level); }
  private wired: number[][] = [];
  setWires(list: [number, number][]) { const old = this.wired; this.wired = ends(list); old.forEach((to, i) => { if (!this.wired[i]) for (const j of to) this.release(j); }); this.wired.forEach((_, i) => this.carry(i)); }
  private carry(i: number) { const s = this.sim.rp2040.gpio[PINS[i]]?.value; for (const j of this.wired[i]) { if (s === GPIOPinState.High || s === GPIOPinState.Low) this.setPin(j, s === GPIOPinState.High); else this.release(j); } }
  private release(i: number) { const p = this.sim.rp2040.gpio[PINS[i]]; if (!p) return; this.driven.delete(PINS[i]); this.feed(PINS[i], p.value === GPIOPinState.InputPullUp); }
  setAnalog(channel: number, volts: number) { this.volts[channel] = volts; this.sim.rp2040.adc.channelValues[channel] = Math.round((volts / 3.3) * 4095); }
  send(data: Uint8Array) { const u = this.sim.rp2040.uart[0]; for (const b of data) this.usb.sendSerialByte(b); if (u.enabled && u.rxEnabled) this.waiting.push(...data); this.receive(); }
  /** Bytes on their way to UART0. Its buffer holds 32; the rest follows when there is room. */
  private waiting: number[] = [];
  private receive() { const u = this.sim.rp2040.uart[0]; while (this.waiting.length && !(u.flags & 0x40)) u.feedByte(this.waiting.shift()!); }

  pins(): PinView[] {
    const span = this.nanos - this.frame;
    const list = PINS.map((pin, i): PinView => {
      const g = this.sim.rp2040.gpio[pin], s = g.value, out = s === GPIOPinState.High || s === GPIOPinState.Low;
      const high = this.high[i] + (s === GPIOPinState.High ? this.nanos - Math.max(this.since[i], this.frame) : 0);
      return { name: 'GP' + pin, mode: out ? 'out' : s === GPIOPinState.InputPullUp ? 'pullup' : s === GPIOPinState.InputPullDown ? 'pulldown' : 'in', level: out ? s === GPIOPinState.High : g.inputValue, duty: span > 0 ? Math.min(1, high / span) : 0 };
    });
    this.high.fill(0); this.since.fill(this.nanos); this.frame = this.nanos;
    return list;
  }
  /** The machines of the PIO work beside the processor, each with its own divider. */
  private pio(nanos: number) {
    const { pio, clkSys } = this.sim.rp2040;
    pio.forEach((p, k) => {
      if (p.stopped) return;
      p.machines.forEach((m, i) => {
        if (!m.enabled) return; const x = k * 4 + i; this.work[x] += (nanos * clkSys) / 1e9 / ((m.clockDivInt || 65536) + m.clockDivFrac / 256);
        while (this.work[x] >= 1) { const before = m.cycles; m.step(); this.work[x] -= Math.max(1, m.cycles - before); }
      });
      p.checkChangedPins();
    });
  }
  run(ms: number, o: { budget?: number; done?: () => boolean } = {}): Stop {
    const end = this.nanos + ms * 1e6, limit = o.budget ? performance.now() + o.budget : Infinity;
    let n = 0, { rp2040, clock } = this.sim, { core } = rp2040, cycle = 1e9 / rp2040.clkSys;
    while (this.nanos < end && !this.halted) {
      const [a, b] = rp2040.pio, pio = !a.stopped || !b.stopped; let nanos: number;
      // A sleeping core jumps straight to the next timer event, or on in small steps while a PIO works.
      if (core.waiting) { const next = clock.nanosToNextAlarm; nanos = next > 0 ? Math.min(next, end - this.nanos, pio ? 1000 : Infinity) : 1000; } else nanos = core.executeInstruction() * cycle;
      clock.tick(nanos); if (pio) this.pio(nanos);
      if (this.restart) { this.reboot(); ({ rp2040, clock } = this.sim); core = rp2040.core; cycle = 1e9 / rp2040.clkSys; }
      if ((++n & 0x3ff) === 0) { if (this.waiting.length) this.receive(); cycle = 1e9 / rp2040.clkSys; if (o.done?.()) return 'done'; if (performance.now() > limit) return 'time'; }
    }
    return 'time';
  }
}
