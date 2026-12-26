// How long a battery lasts, for a board that works for a moment and then sleeps.
export interface Phase { name: string; /** mA */ current: number; /** seconds */ seconds: number }
export interface Battery { /** mAh */ capacity: number; /** Part of it that can be used, in percent: the board stops before the cell is empty. */ usable: number; /** Percent of the charge a cell loses by itself in a month. */ loss: number; phases: Phase[] }
export interface Life { /** mA */ average: number; hours: number; /** Part of the charge each phase takes, 0 to 1; the last one is what the battery loses by itself. */ shares: number[]; cycle: number }
const MONTH = 730; // hours: 365 days / 12

/** Nothing for numbers that make no sense. The battery loses less by itself as it gets empty: dQ/dt = -I - s·Q. */
export function life(b: Battery): Life | undefined {
  const cycle = b.phases.reduce((n, p) => n + p.seconds, 0), ok = (n: number) => Number.isFinite(n) && n >= 0;
  if (!(b.capacity > 0) || !(b.usable > 0 && b.usable <= 100) || !(ok(b.loss) && b.loss < 100) || !(cycle > 0) || b.phases.some((p) => !ok(p.current) || !ok(p.seconds))) return undefined;
  const average = b.phases.reduce((n, p) => n + p.current * p.seconds, 0) / cycle, charge = b.capacity * b.usable / 100, s = -Math.log(1 - b.loss / 100) / MONTH;
  if (!(average > 0)) return undefined;
  const hours = s ? Math.log(1 + s * charge / average) / s : charge / average, used = average * hours;
  return { average, hours, cycle, shares: [...b.phases.map((p) => (p.current * p.seconds / cycle / average) * (used / charge)), Math.max(0, 1 - used / charge)] };
}
