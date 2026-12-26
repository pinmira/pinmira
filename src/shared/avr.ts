// ATmega168/328P (Uno, Nano, Pro Mini) and ATmega1280/2560 (Mega) on top of avr8js: time, pins,
// analog inputs, serial and source-level stops. No DOM or Node use, so it runs in a worker and in
// tests. Register and vector numbers of the 2560 come from avr-libc's iomxx0_1.h.
import {
  adcConfig, ADCMuxInputType, ADCReference, AVRADC, AVRClock, AVREEPROM, avrInstruction, AVRIOPort, AVRSPI, AVRTimer, AVRTWI, AVRUSART, AVRWatchdog, clockConfig, CPU,
  EEPROMMemoryBackend, eepromConfig, PinState, portAConfig, portBConfig, portCConfig, portDConfig, portEConfig, portFConfig, portGConfig, portHConfig, portJConfig, portKConfig, portLConfig,
  PCINT0, PCINT1, PCINT2, spiConfig, timer0Config, timer1Config, timer2Config, twiConfig, usart0Config, watchdogConfig, type AVRPortConfig, type AVRTimerConfig,
} from 'avr8js';
import { ends, type Chip, type ChipId, type PinView, type Stop } from './chip';

export function loadHex(text: string, size = 32768): Uint8Array {
  const flash = new Uint8Array(size).fill(0xff);
  let base = 0;
  for (const line of text.split(/\r?\n/)) {
    if (line[0] !== ':') continue;
    const b = Uint8Array.from(line.slice(1).match(/../g) ?? [], (x) => parseInt(x, 16));
    if (b.reduce((a, x) => a + x, 0) & 0xff) throw new Error('HEX checksum error');
    const n = b[0], address = (b[1] << 8) | b[2], data = b.subarray(4, 4 + n);
    if (b[3] === 0) { if (base + address + n > size) throw new Error('Program is larger than the simulated chip'); flash.set(data, base + address); }
    else if (b[3] === 1) break;
    else if (b[3] === 2) base = ((data[0] << 8) | data[1]) << 4;
    else if (b[3] === 4) base = ((data[0] << 8) | data[1]) << 16;
  }
  return flash;
}

interface Spec {
  flash: number; ram: number; ramStart: number; eeprom: number; ports: Record<string, AVRPortConfig>; pins: string[]; analog: number; analogStart: number;
  timers: AVRTimerConfig[]; adc: typeof adcConfig; usart: typeof usart0Config; more?: (typeof usart0Config)[]; twi: number; spi: number; ee: number; wdt: number;
}
const seq = (port: string, from: number, to: number) => Array.from({ length: Math.abs(to - from) + 1 }, (_, i) => port + (from + Math.sign(to - from) * i));

const small = (flash: number, ram: number, eeprom: number): Spec => ({
  flash, ram, ramStart: 0x100, eeprom, ports: { B: portBConfig, C: portCConfig, D: portDConfig }, pins: [...seq('D', 0, 7), ...seq('B', 0, 5), ...seq('C', 0, 5)], analog: 6, analogStart: 14,
  timers: [timer0Config, timer1Config, timer2Config], adc: adcConfig, usart: usart0Config, twi: twiConfig.twiInterrupt, spi: spiConfig.spiInterrupt, ee: eepromConfig.eepromReadyInterrupt, wdt: watchdogConfig.watchdogInterrupt,
});

/** Data sheet (EIFR): "This flag is always cleared when INT0 is configured as a level interrupt." avr8js leaves the flag set, and a button released while the interrupt is off would fire later. */
class Port extends AVRIOPort {
  constructor(core: CPU, own: AVRPortConfig) {
    super(core, own);
    const io = this as unknown as { toggleInterrupt(pin: number, rising: boolean): void }, usual = io.toggleInterrupt;
    io.toggleInterrupt = (pin, rising) => { usual.call(this, pin, rising); const x = own.externalInterrupts[pin]; if (x && !((core.data[x.EICR] >> x.iscOffset) & 3)) core.data[x.EIFR] &= ~(1 << x.index); };
  }
}
/** INT0-3 are on PD0-3 and INT4-7 on PE4-7. A vector takes two words. */
const ext = (n: number) => ({ EICR: n < 4 ? 0x69 : 0x6a, EIMSK: 0x3d, EIFR: 0x3c, index: n, iscOffset: (n % 4) * 2, interrupt: (n + 1) * 2 });
const at = (p: AVRPortConfig, bit: number): [number, number] => [p.PORT, bit];
const wide = (base: AVRTimerConfig, vector: number, r: Partial<AVRTimerConfig>, out: [number, number][], clock: [number, number]): AVRTimerConfig => ({
  ...base, captureInterrupt: vector * 2, compAInterrupt: (vector + 1) * 2, compBInterrupt: (vector + 2) * 2, compCInterrupt: (vector + 3) * 2, ovfInterrupt: (vector + 4) * 2, OCFC: 8, OCIEC: 8, ...r,
  compPortA: out[0][0], compPinA: out[0][1], compPortB: out[1][0], compPinB: out[1][1], compPortC: out[2][0], compPinC: out[2][1], externalClockPort: clock[0], externalClockPin: clock[1],
});
const registers = (a: number, tifr: number, timsk: number) => ({ TCCRA: a, TCCRB: a + 1, TCCRC: a + 2, TCNT: a + 4, ICR: a + 6, OCRA: a + 8, OCRB: a + 10, OCRC: a + 12, TIFR: tifr, TIMSK: timsk });
/** The further serial ports of the Mega; `vector` is the first of their three. */
const serial = (a: number, vector: number): typeof usart0Config => ({ ...usart0Config, UCSRA: a, UCSRB: a + 1, UCSRC: a + 2, UBRRL: a + 4, UBRRH: a + 5, UDR: a + 6, rxCompleteInterrupt: vector * 2, dataRegisterEmptyInterrupt: vector * 2 + 2, txCompleteInterrupt: vector * 2 + 4 });
const mega = (flash: number): Spec => ({
  flash, ram: 8192, ramStart: 0x200, eeprom: 4096,
  ports: {
    A: portAConfig, B: { ...portBConfig, pinChange: { ...PCINT0, pinChangeInterrupt: 18 } }, C: { ...portCConfig, pinChange: undefined },
    D: { ...portDConfig, pinChange: undefined, externalInterrupts: [ext(0), ext(1), ext(2), ext(3)] },
    E: { ...portEConfig, pinChange: { ...PCINT1, pinChangeInterrupt: 20, mask: 1 }, externalInterrupts: [null, null, null, null, ext(4), ext(5), ext(6), ext(7)] },
    F: portFConfig, G: portGConfig, H: portHConfig, J: { ...portJConfig, pinChange: { ...PCINT1, pinChangeInterrupt: 20, mask: 0x7f, offset: 1 } },
    K: { ...portKConfig, pinChange: { ...PCINT2, pinChangeInterrupt: 22 } }, L: portLConfig,
  },
  pins: ['E0', 'E1', 'E4', 'E5', 'G5', 'E3', 'H3', 'H4', 'H5', 'H6', 'B4', 'B5', 'B6', 'B7', 'J1', 'J0', 'H1', 'H0', 'D3', 'D2', 'D1', 'D0', ...seq('A', 0, 7), ...seq('C', 7, 0), 'D7', 'G2', 'G1', 'G0', ...seq('L', 7, 0), 'B3', 'B2', 'B1', 'B0', ...seq('F', 0, 7), ...seq('K', 0, 7)],
  analog: 16, analogStart: 54,
  timers: [
    { ...timer0Config, compAInterrupt: 42, compBInterrupt: 44, ovfInterrupt: 46, compPortA: portBConfig.PORT, compPinA: 7, compPortB: portGConfig.PORT, compPinB: 5, externalClockPort: portDConfig.PORT, externalClockPin: 7 },
    wide(timer1Config, 16, registers(0x80, 0x36, 0x6f), [at(portBConfig, 5), at(portBConfig, 6), at(portBConfig, 7)], at(portDConfig, 6)),
    { ...timer2Config, compAInterrupt: 26, compBInterrupt: 28, ovfInterrupt: 30, compPortA: portBConfig.PORT, compPinA: 4, compPortB: portHConfig.PORT, compPinB: 6 },
    wide(timer1Config, 31, registers(0x90, 0x38, 0x71), [at(portEConfig, 3), at(portEConfig, 4), at(portEConfig, 5)], at(portEConfig, 6)),
    wide(timer1Config, 41, registers(0xa0, 0x39, 0x72), [at(portHConfig, 3), at(portHConfig, 4), at(portHConfig, 5)], at(portHConfig, 7)),
    wide(timer1Config, 46, registers(0x120, 0x3a, 0x73), [at(portLConfig, 3), at(portLConfig, 4), at(portLConfig, 5)], at(portLConfig, 2)),
  ],
  adc: {
    ...adcConfig, adcInterrupt: 58, numChannels: 16, muxInputMask: 0x3f, adcReferences: [ADCReference.AREF, ADCReference.AVCC, ADCReference.Internal1V1, ADCReference.Internal2V56],
    muxChannels: { ...Object.fromEntries(Array.from({ length: 16 }, (_, i) => [i < 8 ? i : 24 + i, { type: ADCMuxInputType.SingleEnded, channel: i }])), 30: { type: ADCMuxInputType.Constant, voltage: 1.1 }, 31: { type: ADCMuxInputType.Constant, voltage: 0 } },
  },
  usart: { ...usart0Config, rxCompleteInterrupt: 50, dataRegisterEmptyInterrupt: 52, txCompleteInterrupt: 54 }, more: [serial(0xc8, 36), serial(0xd0, 51), serial(0x130, 54)], twi: 78, spi: 48, ee: 60, wdt: 24,
});
const SPECS: Record<string, () => Spec> = {
  atmega168: () => small(16384, 1024, 512), atmega168p: () => small(16384, 1024, 512), atmega328: () => small(32768, 2048, 1024), atmega328p: () => small(32768, 2048, 1024),
  atmega1280: () => mega(131072), atmega2560: () => mega(262144),
};

/** The library counts one cycle for CBI; the data sheet of the ATmega328P says two, as for SBI. CBI is the only write that names a single bit and leaves it at 0, so nothing has to be checked for the other instructions. */
class Memory extends EEPROMMemoryBackend { changed = false; writeMemory(address: number, value: number) { this.changed = true; super.writeMemory(address, value); } eraseMemory(address: number) { this.changed = true; super.eraseMemory(address); } get bytes() { return (this as unknown as { memory: Uint8Array }).memory; } }
/** Fast PWM with a small compare value: when the counter wraps and has passed that value in the same step, the pin ends low. The library sets it last and shows 100 % instead of almost 0. */
function exact(t: AVRTimer) {
  type Inner = { updateCompPin(c: number, pin: 'A' | 'B' | 'C', bottom?: boolean): void; tcnt: number; ocrA: number; ocrB: number; ocrC: number };
  const x = t as unknown as Inner, usual = x.updateCompPin;
  x.updateCompPin = (c, pin, bottom) => { usual.call(t, c, pin, bottom); if (bottom && x.tcnt >= x[`ocr${pin}`]) usual.call(t, c, pin); };
}
type Due = { cycles: number; callback(): void; next: Due | null };
class Cpu extends CPU {
  /** The library handles one due event per instruction. With several timers a write to a counter then took effect too late, and it read a few cycles short. */
  tick() {
    const c = this as unknown as { nextClockEvent: Due | null; clockEventPool: Due[] };
    for (let e = c.nextClockEvent; e && e.cycles <= this.cycles; e = c.nextClockEvent) { e.callback(); c.nextClockEvent = e.next; if (c.clockEventPool.length < 10) c.clockEventPool.push(e); }
    super.tick();
  }
  writeData(address: number, value: number, mask = 0xff) { if (mask !== 0xff && !(value & mask)) this.cycles++; super.writeData(address, value, mask); } }
export class Avr implements Chip {
  readonly cpu: CPU;
  readonly hz: number;
  readonly analog: { names: string[]; volts: number };
  private spec: Spec;
  private ports: Record<string, AVRIOPort>;
  private at: { port: AVRIOPort; bit: number; name: string }[];
  private adc: AVRADC;
  private usart: AVRUSART;
  private rx: number[] = [];
  private high: Float64Array;
  private since: Float64Array;
  private frame = 0;
  private driven = new Set<number>();
  onSerial: (byte: number) => void = () => {};
  /** Output of Serial1, Serial2 and Serial3. */
  onOther: (port: number, byte: number) => void = () => {};
  /** Word addresses. */
  breakpoints = new Set<number>();

  constructor(hex: string, id: Pick<ChipId, 'mcu' | 'hz' | 'variant'> = { mcu: 'atmega328p', hz: 16e6, variant: 'standard' }) {
    const s = SPECS[id.mcu]?.();
    if (!s) throw new Error('No simulator for ' + id.mcu);
    this.spec = s; this.hz = id.hz;
    // avr8js reserves 0x100 bytes for registers; the bigger chips have 0x200.
    this.cpu = new Cpu(new Uint16Array(loadHex(hex, s.flash).buffer), s.ram + s.ramStart - 0x100);
    this.ports = Object.fromEntries(Object.entries(s.ports).map(([k, c]) => [k, new Port(this.cpu, c)]));
    this.at = s.pins.map((p, i) => ({ port: this.ports[p[0]], bit: Number(p.slice(1)), name: i < s.analogStart ? 'D' + i : 'A' + (i - s.analogStart) }));
    this.high = new Float64Array(s.pins.length); this.since = new Float64Array(s.pins.length);
    for (const c of s.timers) exact(new AVRTimer(this.cpu, c));
    this.adc = new AVRADC(this.cpu, s.adc);
    new AVRTWI(this.cpu, { ...twiConfig, twiInterrupt: s.twi }, this.hz);
    new AVRSPI(this.cpu, { ...spiConfig, spiInterrupt: s.spi }, this.hz);
    new AVREEPROM(this.cpu, this.memory = new Memory(s.eeprom), { ...eepromConfig, eepromReadyInterrupt: s.ee });
    new AVRWatchdog(this.cpu, { ...watchdogConfig, watchdogInterrupt: s.wdt }, new AVRClock(this.cpu, this.hz, clockConfig));
    this.usart = new AVRUSART(this.cpu, s.usart, this.hz);
    this.usart.onByteTransmit = (b) => { if (this.usart.txEnable) this.onSerial(b); }; // Without Serial.begin nothing leaves the chip.
    this.usart.onRxComplete = () => this.feed();
    s.more?.forEach((c, i) => { const u = new AVRUSART(this.cpu, c, this.hz); u.onByteTransmit = (b) => { if (u.txEnable) this.onOther(i + 1, b); }; });
    // Boards such as the Nano also bring out the two analog-only inputs.
    this.analog = { names: Array.from({ length: id.variant === 'eightanaloginputs' ? 8 : s.analog }, (_, i) => 'A' + i), volts: 5 };
    this.at.forEach(({ port, bit }, i) => port.addListener((now, before) => {
      if (!(((now ^ before) >> bit) & 1)) return;
      if ((before >> bit) & 1) this.high[i] += this.cpu.cycles - this.since[i];
      this.since[i] = this.cpu.cycles;
      if (this.wired[i]) this.carry(i);
    }));
    // An open input follows its pull-up.
    for (const c of Object.values(s.ports)) for (const register of [c.PORT, c.DDR]) {
      const mine = this.at.map((x, i) => ({ ...x, i })).filter((x) => x.port.portConfig.PORT === c.PORT);
      const write = this.cpu.writeHooks[register];
      this.cpu.writeHooks[register] = (value, old, address, mask) => {
        const done = write(value, old, address, mask);
        for (const { port, bit, i } of mine) { if (!this.driven.has(i)) port.setPin(bit, port.pinState(bit) === PinState.InputPullUp); if (this.wired[i]) this.carry(i); } // An input that becomes an output with level 0 changes no bit of the port.
        return done;
      };
    }
  }
  get ms() { return (this.cpu.cycles / this.hz) * 1000; }
  /** First RAM address; lower ones are registers. */
  get ramStart() { return this.spec.ramStart; }

  setPin(pin: number, level: boolean) { const p = this.at[pin]; if (!p) return; this.driven.add(pin); p.port.setPin(p.bit, level); }
  private memory: Memory;
  /** What the EEPROM holds, when it was written since the last call. */
  eepromChange(): Uint8Array | undefined { if (!this.memory.changed) return undefined; this.memory.changed = false; return this.memory.bytes.slice(); }
  loadEeprom(d: Uint8Array) { if (d.length === this.memory.bytes.length) this.memory.bytes.set(d); }
  private wired: number[][] = [];
  setWires(list: [number, number][]) { const old = this.wired; this.wired = ends(list); old.forEach((to, i) => { if (!this.wired[i]) for (const j of to) this.release(j); }); this.wired.forEach((_, i) => this.carry(i)); }
  /** Hands the level of an output over to the pins it is wired to. */
  private carry(i: number) { const p = this.at[i]; if (!p) return; const s = p.port.pinState(p.bit); for (const j of this.wired[i]) { if (s === PinState.High || s === PinState.Low) this.setPin(j, s === PinState.High); else this.release(j); } }
  private release(i: number) { const p = this.at[i]; if (!p) return; this.driven.delete(i); p.port.setPin(p.bit, p.port.pinState(p.bit) === PinState.InputPullUp); }
  setAnalog(channel: number, volts: number) { this.adc.channelValues[channel] = volts; }
  send(data: Uint8Array) { this.rx.push(...data); this.feed(); }
  private feed() { if (this.rx.length && this.usart.writeByte(this.rx[0])) this.rx.shift(); }

  pins(): PinView[] {
    const span = this.cpu.cycles - this.frame;
    const list = this.at.map(({ port, bit, name }, i): PinView => {
      const s = port.pinState(bit), out = s === PinState.High || s === PinState.Low;
      const level = out ? s === PinState.High : !!((this.cpu.data[port.portConfig.PIN] >> bit) & 1);
      const high = this.high[i] + (s === PinState.High ? this.cpu.cycles - Math.max(this.since[i], this.frame) : 0);
      return { name, mode: out ? 'out' : s === PinState.InputPullUp ? 'pullup' : 'in', level, duty: span > 0 ? Math.min(1, high / span) : level ? 1 : 0 };
    });
    this.high.fill(0); this.since.fill(this.cpu.cycles); this.frame = this.cpu.cycles;
    return list;
  }

  /** Runs one instruction. Returns 1 when it entered a function or an interrupt and -1 when it left one. */
  step(): number {
    const { cpu } = this, from = cpu.pc, op = cpu.progMem[from];
    avrInstruction(cpu);
    // RET and RETI; CALL; RCALL; ICALL and EICALL.
    let depth = op === 0x9508 || op === 0x9518 ? -1 : (op & 0xfe0e) === 0x940e || (op & 0xf000) === 0xd000 || op === 0x9509 || op === 0x9519 ? 1 : 0;
    const pc = cpu.pc;
    cpu.tick();
    if (cpu.pc !== pc) depth++; // An interrupt came in between.
    return depth;
  }
  run(ms: number, o: { budget?: number; done?: () => boolean } = {}): Stop {
    const end = this.cpu.cycles + (ms / 1000) * this.hz, limit = o.budget ? performance.now() + o.budget : Infinity, { cpu, breakpoints } = this, watch = breakpoints.size > 0;
    let n = 0;
    while (cpu.cycles < end) {
      avrInstruction(cpu); cpu.tick();
      if (watch && breakpoints.has(cpu.pc)) return 'breakpoint';
      if ((++n & 0x3ff) === 0) { this.feed(); if (o.done?.()) return 'done'; if ((n & 0x3fff) === 0 && performance.now() > limit) return 'time'; }
    }
    return 'time';
  }
}
