// What the simulator needs from any simulated chip.
export interface PinView { name: string; mode: 'in' | 'pullup' | 'pulldown' | 'out'; level: boolean; duty: number }
export type Stop = 'time' | 'breakpoint' | 'done';
export interface Chip {
  readonly ms: number;
  /** Names and highest voltage of the analog inputs. */
  readonly analog: { names: string[]; volts: number };
  onSerial: (byte: number) => void;
  /** Runs for simulated milliseconds; stops early on a breakpoint, on `done`, or at the wall-clock budget. */
  run(ms: number, o?: { budget?: number; done?: () => boolean }): Stop;
  /** Current state; duty is the share of time high since the last call. */
  pins(): PinView[];
  setPin(pin: number, level: boolean): void;
  /** Wires between two pins. An output drives the pin at the other end. */
  setWires(list: [number, number][]): void;
  setAnalog(channel: number, volts: number): void;
  send(data: Uint8Array): void;
}
export interface ChipId { kind: 'avr' | 'pico'; mcu: string; hz: number; variant: string }

/** Free pins of the Pico in the order of its simulator; GPIO23, 24 and 29 are used by the board itself. */
export const PICO_PINS = [...Array.from({ length: 23 }, (_, i) => i), 25, 26, 27, 28];
/** Number of a pin written as in a program: D13 of the Uno, GP15 of the Pico. */
export const pinNumber = (name: string) => (name.startsWith('GP') ? PICO_PINS.indexOf(Number(name.slice(2))) : Number(name.slice(1)));
/** For every pin, the pins it is wired to. */
export function ends(list: [number, number][]): number[][] { const m: number[][] = []; for (const [a, b] of list) if (a !== b) { (m[a] ??= []).push(b); (m[b] ??= []).push(a); } return m; }

/** Which simulated chip fits a board, from the board package's own build properties. */
export function chipFor(p: Record<string, string> | undefined): ChipId | undefined {
  if (!p) return undefined;
  const mcu = (p['build.mcu'] ?? '').toLowerCase(), hz = parseInt(p['build.f_cpu'] ?? '') || 0, variant = p['build.variant'] ?? '';
  if (/^atmega(168p?|328p?|1280|2560)$/.test(mcu)) return { kind: 'avr', mcu, hz: hz || 16e6, variant };
  // Boards with a wireless module wait for a chip that is not simulated.
  if (p['build.chip'] === 'rp2040' && !/_W\b|WIFI|WIRELESS|CYW43/i.test(`${p['build.board']} ${p['build.extra_flags'] ?? ''}`)) return { kind: 'pico', mcu: 'rp2040', hz: hz || 125e6, variant };
  return undefined;
}
