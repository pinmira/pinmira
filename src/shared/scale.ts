// Size of the interface for a window. 1 is the design size, 1440 x 860.
// On bigger windows a part of the extra room goes to bigger text and the rest to more content;
// small windows get smaller controls, but never text that is hard to read.
export const SCALES = [80, 90, 100, 110, 125, 150, 175, 200];
export function uiScale(width: number, height: number, percent: number): number {
  if (percent) return percent / 100;
  const room = Math.min(width / 1440, height / 860);
  return Math.round(Math.min(2.5, Math.max(0.85, room ** 0.7)) * 20) / 20;
}
/** The next step up (1) or down (-1) from the current size, in percent. */
export function nextScale(now: number, way: 1 | -1): number {
  const p = Math.round(now * 100);
  return way > 0 ? SCALES.find((x) => x > p) ?? SCALES.at(-1)! : SCALES.findLast((x) => x < p) ?? SCALES[0];
}
