import { useEffect, useMemo, useReducer, useRef, useState } from 'react';
import uPlot from 'uplot';
import 'uplot/dist/uPlot.min.css';
import type { CrashFrame, Diagnostic, SerialOptions } from '../../shared/api';
import { t } from './i18n';
import { drawXY } from './xy';
import { Icon } from './icons';
import { lintText, useIntel } from './intel';
import { pyHint } from '../../shared/python';
import { explain } from '../../shared/explain';
import { call, guard, includeLibrary, openFile, selectPort, toast, useStore } from './store';
import { sendToSim, useSim } from './sim';
import { lineHex, lineText, stream, type Line } from './stream';

export const COLORS = ['#5aa9e6', '#f0a35e', '#7ccf8a', '#f28ba8', '#c58bf2', '#e6c34a', '#5fd0c5', '#d98c6a'];
const BAUDS = [300, 1200, 2400, 4800, 9600, 19200, 38400, 57600, 74880, 115200, 230400, 250000, 460800, 500000, 921600, 1000000, 2000000];

/** Re-renders at most once per animation frame while serial data arrives. */
function useStream() {
  const [, draw] = useReducer((n: number) => n + 1, 0);
  useEffect(() => { let id = 0; const off = stream.subscribe(() => { id ||= requestAnimationFrame(() => { id = 0; draw(); }); }); return () => { off(); cancelAnimationFrame(id); }; }, []);
}

/** Copies the whole output; stands beside the tabs, so it covers no text. */
export function CopyOutput() {
  const some = useStore((s) => s.output.length > 0), copy = () => guard(async () => { await call('app.copy', useStore.getState().output.map((o) => o.text).join('')); toast(t('copied')); });
  return some ? <button className="outcopy" onClick={copy}>{t('copy')}</button> : null;
}
export function Output() {
  const output = useStore((s) => s.output), box = useRef<HTMLDivElement>(null), stick = useRef(true);
  useEffect(() => { const b = box.current; if (b && stick.current) b.scrollTop = b.scrollHeight; }, [output]);
  return <div className="out" ref={box} onScroll={(e) => { const b = e.currentTarget; stick.current = b.scrollHeight - b.scrollTop - b.clientHeight < 30; }}>{output.map((o, i) => <span key={i} className={o.error ? 'err' : ''}>{o.text}</span>)}</div>;
}

/** Build messages, live code notes and board checks in one list, worst first. */
export function useProblems(): Diagnostic[] {
  const built = useStore((s) => s.diagnostics), language = useStore((s) => s.settings?.language), { notes, lints } = useIntel();
  return useMemo(() => {
    const seen = new Set(built.map((d) => `${d.file.toLowerCase()}:${d.line}`)), rank = (d: Diagnostic) => (/error/i.test(d.severity) ? 0 : /warn/i.test(d.severity) ? 1 : 2);
    return [...built, ...Object.values(notes).flat().filter((n) => !seen.has(`${n.file.toLowerCase()}:${n.line}`)), ...lints.map((l) => ({ severity: 'WARNING', message: lintText(l), file: l.file, line: l.line, column: l.column }))].sort((a, b) => rank(a) - rank(b));
  }, [built, notes, lints, language]);
}

export function Problems() {
  const list = useProblems();
  if (!list.length) return <p className="pad dim">{t('noProblems')}</p>;
  return <div className="scroll">{list.map((d, i) => { const bad = /error/i.test(d.severity); const py = /\.py$/i.test(d.file) ? pyHint(d.message) : undefined, hint = /\.py$/i.test(d.file) ? py ? { text: py } as ReturnType<typeof explain> : undefined : explain(d.message); return <div key={i}><button className="prob" onClick={() => openFile(d.file, d.line, d.column)}><span className={bad ? 'err' : 'wrn'}><Icon name={bad ? 'error' : 'warn'} size={15} /></span><span>{d.message}</span><em>{d.file.split(/[\\/]/).pop()}:{d.line}</em></button>{hint && <div className="probhint"><span>{hint.text}</span>{hint.header && <button className="btn small" onClick={() => useStore.setState({ panel: 'libraries', findLibrary: 'provides=' + hint.header!.split('/').pop() })}>{t('findLib')}</button>}{hint.include && <button className="btn small" onClick={() => includeLibrary([hint.include!])}>{t('include')}</button>}</div>}</div>; })}</div>;
}

// ---- connection bar, shared by monitor and plotter -------------------------
const useOptions = (() => {
  let o: Omit<SerialOptions, 'path'> = { baudRate: 115200, dataBits: 8, parity: 'none', stopBits: 1, dtr: true, rts: true };
  try { o = { ...o, ...JSON.parse(localStorage.getItem('serial') ?? '{}') }; } catch { /* Use the defaults. */ }
  return () => { const [v, set] = useState(o); return [v, (p: Partial<typeof o>) => { o = { ...o, ...p }; localStorage.setItem('serial', JSON.stringify(o)); set(o); }] as const; };
})();
function Connection() {
  const { serial, port, ports } = useStore(), [o, set] = useOptions(), sim = useSim((s) => s.state !== 'off');
  const reopen = async (p: Partial<typeof o>) => { set(p); if (serial.open) await guard(() => call('serial.open', { ...o, ...p, path: serial.path })); };
  const signal = async (p: { dtr?: boolean; rts?: boolean }) => { set(p); if (serial.open) await guard(() => call('serial.signals', p)); };
  if (sim) return <b className="simtag">{t('simulator')}</b>;
  return <>
    <select aria-label={t('port')} value={serial.open ? serial.path : port} disabled={serial.open} onChange={(e) => void selectPort(e.target.value)}><option value="">{t('noPort')}</option>{[...new Set([port, ...ports.filter((p) => p.protocol === 'serial').map((p) => p.address)])].filter(Boolean).map((p) => <option key={p}>{p}</option>)}</select>
    <select aria-label="baud" value={o.baudRate} onChange={(e) => reopen({ baudRate: Number(e.target.value) })}>{BAUDS.map((b) => <option key={b} value={b}>{b} baud</option>)}</select>
    <select aria-label="format" value={`${o.dataBits}${o.parity[0].toUpperCase()}${o.stopBits}`} onChange={(e) => { const [d, p, s] = e.target.value; void reopen({ dataBits: Number(d) as 7 | 8, parity: p === 'N' ? 'none' : p === 'E' ? 'even' : 'odd', stopBits: Number(s) as 1 | 2 }); }}>{['8N1', '8N2', '8E1', '8O1', '7N1', '7E1', '7O1'].map((x) => <option key={x}>{x}</option>)}</select>
    <button className={serial.open ? 'btn' : 'btn main'} disabled={!serial.open && !port} onClick={() => guard(() => (serial.open ? call('serial.close') : call('serial.open', { ...o, path: port })))}>{serial.open ? t('disconnect') : t('connect')}</button>
    <label><input type="checkbox" checked={o.dtr} onChange={(e) => signal({ dtr: e.target.checked })} />DTR</label>
    <label><input type="checkbox" checked={o.rts} onChange={(e) => signal({ rts: e.target.checked })} />RTS</label>
  </>;
}

// ---- serial monitor --------------------------------------------------------
const ROW = 19;
const stamp = (ms: number) => { const d = new Date(ms); return `${d.toTimeString().slice(0, 8)}.${String(d.getMilliseconds()).padStart(3, '0')}`; };
export function Monitor() {
  useStream();
  const python = useStore((s) => s.python), pyRunning = useStore((s) => s.pyRunning), port = useStore((s) => s.port);
  const serial = useStore((s) => s.serial), sim = useSim((s) => s.state !== 'off'), live = serial.open || sim;
  const [hex, setHex] = useState(false), [time, setTime] = useState(true), [filter, setFilter] = useState(''), [paused, setPaused] = useState<{ lines: Line[]; partial?: Line }>();
  const [text, setText] = useState(''), [end, setEnd] = useState(python ? '\r' : '\n'), [sendHex, setSendHex] = useState(false), [top, setTop] = useState(0), [height, setHeight] = useState(200);
  useEffect(() => setEnd(python ? '\r' : '\n'), [python]); // Python's prompt ends a line with CR.
  const box = useRef<HTMLDivElement>(null), stick = useRef(true), history = useRef<string[]>([]), at = useRef(0);
  useEffect(() => { const o = new ResizeObserver(() => setHeight(box.current?.clientHeight ?? 200)); o.observe(box.current!); return () => o.disconnect(); }, []);
  const src = paused?.lines ?? stream.lines, partial = paused ? paused.partial : stream.partial;
  const f = filter.toLowerCase();
  const lines = useMemo(() => (f ? src.filter((l) => lineText(l).toLowerCase().includes(f)) : src), [src, src.length, f, stream.version]);
  const count = lines.length + (partial && !f ? 1 : 0);
  useEffect(() => { const b = box.current; if (b && stick.current && !paused) b.scrollTop = b.scrollHeight; });
  const first = Math.max(0, Math.floor(top / ROW) - 10), last = Math.min(count, first + Math.ceil(height / ROW) + 20);
  const send = () => guard(async () => {
    let data: Uint8Array;
    if (sendHex) {
      const parts = text.trim().split(/[\s,]+/).map((x) => x.replace(/^0x/i, ''));
      if (!parts.every((x) => /^[0-9a-f]{1,2}$/i.test(x))) { toast(t('sendHexHint'), true); return; }
      data = Uint8Array.from(parts, (x) => parseInt(x, 16));
    } else data = new TextEncoder().encode(text + end);
    if (sim) sendToSim(data); else await call('serial.write', data);
    stream.addSent(sendHex ? data : new TextEncoder().encode(text));
    history.current = [...history.current.filter((x) => x !== text), text].slice(-50); at.current = history.current.length;
    setText('');
  });
  // An ESP crash report is only readable together with the program that was built.
  const result = useStore((s) => s.result), [crash, setCrash] = useState<CrashFrame[]>();
  const crashed = useMemo(() => src.slice(-400).some((l) => !l.sent && /Guru Meditation|Exception \(\d+\)|Backtrace:|>>>stack>>>/.test(lineText(l))), [src, src.length, stream.version]);
  const decode = () => guard(async () => { const list = await call('crash.decode', src.slice(-400).map(lineText).join('\n'), result!); setCrash(list); if (!list.length) toast(t('crashNone'), true); });
  const all = () => lines.map((l) => (time ? stamp(l.time) + '  ' : '') + (l.sent ? '> ' : '') + (hex ? lineHex(l) : lineText(l))).join('\n') + '\n';
  return (
    <div className="mon">
      <div className="bar2"><Connection /><span className="grow" />
        <input className="narrow" value={filter} onChange={(e) => setFilter(e.target.value)} placeholder={t('filter')} />
        <label><input type="checkbox" checked={time} onChange={(e) => setTime(e.target.checked)} />{t('time')}</label>
        <label><input type="checkbox" checked={hex} onChange={(e) => setHex(e.target.checked)} />{t('hex')}</label>
        <button className="btn" onClick={() => setPaused(paused ? undefined : { lines: stream.lines.slice(), partial: stream.partial })}>{paused ? t('resume') : t('pause')}</button>
        <button className={serial.logging ? 'btn rec' : 'btn'} title={serial.logging} onClick={() => guard(async () => { const p = await call('serial.log', !serial.logging); if (p) toast(p); })}>{serial.logging ? t('logging') : t('log')}</button>
        {!sim && <button className={serial.shared ? 'btn rec' : 'btn'} title={t('shareHelp')} onClick={() => guard(() => call('serial.share', !serial.shared))}>{serial.shared ? `TCP ${serial.shared}` : t('share')}</button>}
        <button className="btn" onClick={() => guard(async () => { const p = await call('serial.saveText', 'serial.txt', all()); if (p) toast(`${t('saved')}: ${p}`); })}>{t('saveText')}</button>
        <button className="btn" onClick={() => { stream.clear(); setPaused(undefined); setCrash(undefined); }}>{t('clear')}</button></div>
      {crashed && !crash && <div className="warnbox slim"><Icon name="warn" size={16} /><span className="grow">{t(result ? 'crashFound' : 'crashBuild')}</span><button className="btn small" disabled={!result} onClick={decode}>{t('crashDecode')}</button></div>}
      {!!crash?.length && <div className="crash"><div className="rowx"><b className="grow">{t('crashTitle')}</b><button className="x" aria-label={t('close')} onClick={() => setCrash(undefined)}><Icon name="close" size={13} /></button></div>{crash.map((c, i) => <button key={c.address} className="hit" disabled={!c.file} onClick={() => openFile(c.file, c.line)}><i>{i + 1}</i>{c.name}{c.file && `  ${c.file.split(/[\\/]/).pop()}:${c.line}`}</button>)}</div>}
      <div className="lines" ref={box} onScroll={(e) => { const b = e.currentTarget; stick.current = b.scrollHeight - b.scrollTop - b.clientHeight < ROW * 1.5; setTop(b.scrollTop); }}>
        <div style={{ height: count * ROW }}><div style={{ transform: `translateY(${first * ROW}px)` }}>
          {Array.from({ length: Math.max(0, last - first) }, (_, i) => { const l = lines[first + i] ?? partial; return l && <div key={first + i} className={l.sent ? 'ln sent' : 'ln'}>{time && <i>{stamp(l.time)}</i>}{hex ? lineHex(l) : lineText(l)}</div>; })}
        </div></div>
      </div>
      <div className="bar2"><input className="grow" value={text} disabled={!live} placeholder={sendHex ? t('sendHexHint') : t('sendHint')} onChange={(e) => setText(e.target.value)}
        onKeyDown={(e) => { const h = history.current; if (e.key === 'Enter') void send(); if (e.key === 'ArrowUp' && at.current > 0) setText(h[--at.current]); if (e.key === 'ArrowDown' && at.current < h.length) setText(h[++at.current] ?? ''); }} />
        <label><input type="checkbox" checked={sendHex} onChange={(e) => setSendHex(e.target.checked)} />{t('hex')}</label>
        <select aria-label={t('lineEnd')} value={end} disabled={sendHex} onChange={(e) => setEnd(e.target.value)}><option value="">{t('none')}</option><option value={'\n'}>LF</option><option value={'\r'}>CR</option><option value={'\r\n'}>CR+LF</option></select>
        <button className="btn main" disabled={!live} onClick={send}>{t('send')}</button>
        {python && <><button className="btn" disabled={!live} title="Ctrl+C" onClick={() => guard(async () => { if (sim) sendToSim(Uint8Array.of(3)); else await call('py.stop'); })}>{t('pyStop')}</button>{!sim && <button className="btn" disabled={!live || pyRunning} title={t('pyRestartHelp')} onClick={() => guard(() => call('py.restart', port))}>{t('pyRestart')}</button>}</>}
        <span className="dim">{lines.length} {t('lines')}{serial.dropped > 0 && <b className="err"> · {serial.dropped} {t('dropped')}</b>}</span></div>
    </div>
  );
}

// ---- plotter ---------------------------------------------------------------
export function Plotter() {
  const box = useRef<HTMLDivElement>(null), plot = useRef<uPlot>(undefined), theme = useStore((s) => s.settings?.theme);
  const [span, setSpan] = useState(10), [paused, setPaused] = useState(false), [range, setRange] = useState<[string, string]>(['', '']), [hidden, setHidden] = useState<Set<string>>(new Set()), [names, setNames] = useState<string[]>([]), [stats, setStats] = useState<Record<string, number[]>>({}), [rate, setRate] = useState(0);
  const zoom = useRef<[number, number]>(undefined);
  const [xName, setX] = useState(''), [apart, setApart] = useState(false), xy = useRef<HTMLCanvasElement>(null);
  const view = useRef({ span, range, paused, xName, apart }); view.current = { span, range, paused, xName: names.includes(xName) ? xName : '', apart };

  useEffect(() => {
    if (!names.length || !box.current) return;
    const css = getComputedStyle(document.documentElement), grid = css.getPropertyValue('--line'), ink = css.getPropertyValue('--dim');
    const axis = { stroke: ink, grid: { stroke: grid, width: 1 }, ticks: { stroke: grid } };
    const p = new uPlot({
      width: box.current.clientWidth, height: Math.max(80, box.current.clientHeight), legend: { show: false }, cursor: { drag: { x: true, y: false, setScale: false } }, scales: { x: { time: true, auto: false } }, axes: [{ ...axis, values: (_u, v) => v.map((x) => new Date(x * 1000).toLocaleTimeString(document.documentElement.lang, { hour12: false })) }, ...(apart ? names.filter((n) => !hidden.has(n)).slice(0, 4).map((n, i) => ({ ...axis, size: 60, scale: n, side: i % 2 ? 1 as const : 3 as const, stroke: COLORS[names.indexOf(n) % COLORS.length], grid: { show: !i, stroke: grid, width: 1 } })) : [{ ...axis, size: 60 }])],
      series: [{}, ...names.map((n, i) => ({ label: n, scale: apart ? n : 'y', stroke: COLORS[i % COLORS.length], width: 1.5, spanGaps: true, show: !hidden.has(n), points: { show: false } }))],
      hooks: { setSelect: [(u) => { if (u.select.width > 5) { zoom.current = [u.posToVal(u.select.left, 'x'), u.posToVal(u.select.left + u.select.width, 'x')]; setPaused(true); u.setSelect({ left: 0, top: 0, width: 0, height: 0 }, false); } }] },
    }, [[], ...names.map(() => [])] as uPlot.AlignedData, box.current);
    plot.current = p;
    const o = new ResizeObserver(() => { if (box.current) p.setSize({ width: box.current.clientWidth, height: Math.max(80, box.current.clientHeight) }); });
    o.observe(box.current);
    return () => { o.disconnect(); p.destroy(); plot.current = undefined; };
  }, [names, hidden, theme, apart]);

  useEffect(() => {
    let id = 0, drawn = -1, key = '', lastStats = 0;
    const frame = (now: number) => {
      id = requestAnimationFrame(frame);
      const list = [...stream.series.keys()];
      if (list.join('\0') !== key) { key = list.join('\0'); setNames(list); return; }
      const p = plot.current, v = view.current, x = stream.times, k = `${zoom.current}|${v.span}|${v.range}|${v.xName}|${v.apart}`;
      const stamp2 = v.paused ? -2 : stream.version;
      if (!p || !x.length || (stamp2 === drawn && k === (p as uPlot & { k?: string }).k)) return;
      const [from, to] = zoom.current ?? [v.span ? x[x.length - 1] - v.span : x[0], x[x.length - 1]];
      // Only the visible part is handed to the plot, so long recordings stay fast.
      let a = 0, b = x.length; { let lo = 0, hi = x.length; while (lo < hi) { const m = (lo + hi) >> 1; if (x[m] < from) lo = m + 1; else hi = m; } a = Math.max(0, lo - 1); lo = a; hi = x.length; while (lo < hi) { const m = (lo + hi) >> 1; if (x[m] <= to) lo = m + 1; else hi = m; } b = Math.min(x.length, lo + 1); }
      const cut = list.map((n) => stream.series.get(n)!.slice(a, b));
      p.batch(() => {
        p.setData([x.slice(a, b), ...cut] as uPlot.AlignedData, false);
        p.setScale('x', { min: from, max: to > from ? to : from + 0.001 });
        let lo = Infinity, hi = -Infinity;
        cut.forEach((c, i) => { if (p.series[i + 1].show) for (const q of c) if (q !== null) { if (q < lo) lo = q; if (q > hi) hi = q; } });
        if (v.apart) list.forEach((n, i) => { let a = Infinity, b = -Infinity; for (const q of cut[i]) if (q !== null) { if (q < a) a = q; if (q > b) b = q; } const pad = (b - a) * 0.05 || 1; if (b >= a) p.setScale(n, { min: a - pad, max: b + pad }); });
        const pad = (hi - lo) * 0.05 || 1, r0 = v.range[0].trim(), r1 = v.range[1].trim();
        const min = r0 && Number.isFinite(+r0) ? +r0 : lo - pad, max = r1 && Number.isFinite(+r1) ? +r1 : hi + pad;
        if (!v.apart && Number.isFinite(min) && Number.isFinite(max) && max > min) p.setScale('y', { min, max });
      });
      if (v.xName && xy.current) drawXY(xy.current, v.xName, cut[list.indexOf(v.xName)], list.flatMap((n, i) => (n !== v.xName && p.series[i + 1].show ? [{ name: n, color: COLORS[i % COLORS.length], values: cut[i] }] : [])));
      drawn = stamp2; (p as uPlot & { k?: string }).k = k;
      if (now - lastStats > 250 || v.paused) {
        lastStats = now;
        setStats(Object.fromEntries(list.map((n, i) => { const c = cut[i].filter((q): q is number => q !== null); let lo = Infinity, hi = -Infinity, sum = 0; for (const q of c) { if (q < lo) lo = q; if (q > hi) hi = q; sum += q; } return [n, c.length ? [c[c.length - 1], lo, hi, sum / c.length, hi - lo] : []]; })));
        setRate(b - a > 2 && x[b - 1] > x[a] ? (b - a - 1) / (x[b - 1] - x[a]) : 0);
      }
    };
    id = requestAnimationFrame(frame);
    return () => cancelAnimationFrame(id);
  }, []);
  const n = (v?: number) => (v === undefined ? '' : Math.abs(v) >= 1e6 || (v !== 0 && Math.abs(v) < 1e-3) ? v.toExponential(3) : String(+v.toFixed(3)));
  return (
    <div className="mon">
      <div className="bar2"><Connection /><span className="grow" />
        <label>{t('window')}<select value={span} onChange={(e) => { zoom.current = undefined; setSpan(Number(e.target.value)); }}>{[2, 5, 10, 30, 60, 300].map((s) => <option key={s} value={s}>{s} s</option>)}<option value={0}>{t('all')}</option></select></label>
        {names.length > 1 && <label>X<select value={names.includes(xName) ? xName : ''} onChange={(e) => setX(e.target.value)}><option value="">{t('time')}</option>{names.map((n) => <option key={n}>{n}</option>)}</select></label>}
        {names.length > 1 && <label title={t('apartHelp')}><input type="checkbox" checked={apart} onChange={(e) => setApart(e.target.checked)} />{t('apart')}</label>}
        <label>Y<input className="num" placeholder={t('auto')} value={range[0]} onChange={(e) => setRange([e.target.value, range[1]])} /><input className="num" placeholder={t('auto')} value={range[1]} onChange={(e) => setRange([range[0], e.target.value])} /></label>
        <button className="btn" onClick={() => { const x = stream.times, end = x[x.length - 1]; zoom.current = paused || !x.length ? undefined : [span ? end - span : x[0], end]; setPaused(!paused); }}>{paused ? t('resume') : t('pause')}</button>
        <button className="btn" disabled={!names.length} onClick={() => guard(async () => { const z = zoom.current; const p = await call('serial.saveText', 'plot.csv', stream.csv(z?.[0], z?.[1])); if (p) toast(`${t('saved')}: ${p}`); })}>{t('saveCsv')}</button>
        <button className="btn" onClick={() => { stream.clearPlot(); zoom.current = undefined; }}>{t('clear')}</button></div>
      <div className="plot"><div className={names.includes(xName) ? 'canvas isxy' : 'canvas'} ref={box}>{names.includes(xName) && <canvas ref={xy} className="xy" />}{!names.length && <p className="pad dim">{t('noData')}</p>}</div>
        {names.length > 0 && <table><thead><tr><th>{rate ? `${rate.toFixed(rate < 10 ? 1 : 0)} Hz` : ''}</th><th>{t('last')}</th><th>{t('min')}</th><th>{t('max')}</th><th>{t('mean')}</th><th>{t('pp')}</th></tr></thead>
          <tbody>{names.map((x, i) => <tr key={x} className={hidden.has(x) ? 'off' : ''} onClick={() => setHidden((h) => { const c = new Set(h); if (!c.delete(x)) c.add(x); return c; })}><td><i style={{ background: COLORS[i % COLORS.length] }} />{x}</td>{[0, 1, 2, 3, 4].map((j) => <td key={j}>{n(stats[x]?.[j])}</td>)}</tr>)}</tbody></table>}</div>
    </div>
  );
}
