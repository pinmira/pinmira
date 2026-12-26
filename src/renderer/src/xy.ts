/** Draws series against another series, such as a hysteresis or Lissajous curve. */
export function drawXY(canvas: HTMLCanvasElement, xName: string, x: (number | null)[], series: { name: string; color: string; values: (number | null)[] }[]) {
  const box = canvas.parentElement!, ratio = devicePixelRatio, w = box.clientWidth, h = Math.max(80, box.clientHeight), g = canvas.getContext('2d')!;
  if (canvas.width !== Math.round(w * ratio) || canvas.height !== Math.round(h * ratio)) { canvas.width = Math.round(w * ratio); canvas.height = Math.round(h * ratio); }
  const css = getComputedStyle(document.documentElement), line = css.getPropertyValue('--line'), ink = css.getPropertyValue('--dim');
  g.setTransform(ratio, 0, 0, ratio, 0, 0); g.clearRect(0, 0, w, h); g.font = '11px sans-serif'; g.fillStyle = ink; g.lineWidth = 1;
  const limits = (lists: (number | null)[][]): [number, number] => { let a = Infinity, b = -Infinity; for (const l of lists) for (const v of l) if (v !== null) { if (v < a) a = v; if (v > b) b = v; } const pad = (b - a) * 0.05 || 1; return [a - pad, b + pad]; };
  const [x0, x1] = limits([x]), [y0, y1] = limits(series.map((s) => s.values));
  if (!Number.isFinite(x0) || !Number.isFinite(y0)) return;
  const left = 62, right = w - 14, top = 10, bottom = h - 34, px = (v: number) => left + ((v - x0) / (x1 - x0)) * (right - left), py = (v: number) => bottom - ((v - y0) / (y1 - y0)) * (bottom - top);
  const ticks = (a: number, b: number, n: number) => { const raw = (b - a) / n, p = 10 ** Math.floor(Math.log10(raw)), step = [1, 2, 5, 10].map((m) => m * p).find((s) => s >= raw)!; const out: number[] = []; for (let v = Math.ceil(a / step) * step; v <= b; v += step) out.push(+v.toPrecision(10)); return out; };
  g.strokeStyle = line; g.textAlign = 'center';
  for (const v of ticks(x0, x1, Math.max(2, (right - left) / 90))) { g.beginPath(); g.moveTo(px(v), top); g.lineTo(px(v), bottom); g.stroke(); g.fillText(String(v), px(v), bottom + 14); }
  g.textAlign = 'right';
  for (const v of ticks(y0, y1, Math.max(2, (bottom - top) / 45))) { g.beginPath(); g.moveTo(left, py(v)); g.lineTo(right, py(v)); g.stroke(); g.fillText(String(v), left - 6, py(v) + 4); }
  g.textAlign = 'center'; g.fillText(xName, (left + right) / 2, h - 5);
  for (const s of series) {
    g.strokeStyle = s.color; g.lineWidth = 1.5; g.beginPath();
    let pen = false;
    s.values.forEach((v, i) => { const q = x[i]; if (v === null || q === null) return; if (pen) g.lineTo(px(q), py(v)); else { g.moveTo(px(q), py(v)); pen = true; } });
    g.stroke();
  }
}
