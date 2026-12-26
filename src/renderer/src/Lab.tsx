import { useMemo, useState } from 'react';
import { PICO_PINS } from '../../shared/chip';
import { conflicts, type Pin, type PinUse } from '../../shared/pins';
import { percent, t } from './i18n';
import { Icon } from './icons';
import { kb } from './Panels';
import { canSimulate, clearEeprom, loadTests, pauseSim, runTests, setInput, setSpeed, setVolts, setWires, startSim, stopSim, useSim } from './sim';
import { call, guard, openFile, useStore } from './store';
import { Battery, PinForm } from './Tools';

export const KIND: Record<string, string> = { PWM: '#e6c34a', I2C: '#5aa9e6', SPI: '#c58bf2', UART: '#f28ba8', ADC: '#74c476', DAC: '#3fbf9b', LED: '#f0803c', CAN: '#9aa7ff', USB: '#aab2c0' };
/** Groups long function names such as USART1_TX or TIM2_CH1 into the colour families. */
const family = (f: string) => (/^(USART|UART|LPUART)/.test(f) ? 'UART' : /^I2C/.test(f) ? 'I2C' : /^SPI|^I2S/.test(f) ? 'SPI' : /^L?P?TIM/.test(f) ? 'PWM' : /^ADC/.test(f) ? 'ADC' : /^DAC/.test(f) ? 'DAC' : /CAN/.test(f) ? 'CAN' : /USB/.test(f) ? 'USB' : f in KIND ? f : '');
const families = (p: Pin) => [...new Set(p.functions.map(family))].filter(Boolean);
/** The name people read on the board: D5, A0, GPIO4 or PA9. */
export const pinLabel = (p: Pin) => p.names.find((n) => /^A\d+$/.test(n)) ?? (/^\d+$/.test(p.id) ? (/^P[A-L]\d/.test(p.chip) ? 'D' + p.id : p.id) : p.id);

/** Pins of the Raspberry Pi Pico, for MicroPython projects without a selected board. */
const PICO = { pins: PICO_PINS.map((n): Pin => ({ id: String(n), chip: 'GP' + n, names: [], functions: ['PWM', ...(n > 25 ? ['ADC' + (n - 26)] : []), ...(n === 25 ? ['LED'] : [])] })), uses: [] as PinUse[] };
// ---- pin map ---------------------------------------------------------------
export function Pins() {
  const board = useSim((s) => s.map), details = useStore((s) => s.details), python = useStore((s) => s.python), sketch = useStore((s) => s.sketch), own = python && (!board.pins.length || /^at(mega|tiny)/i.test(details?.properties['build.mcu'] ?? '')), /* No MicroPython on these: the board is left over from another project. */ map = own ? PICO : board, [form, setForm] = useState('');
  const [q, setQ] = useState(''), [used, setUsed] = useState(false), [only, setOnly] = useState('');
  const uses = useMemo(() => Map.groupBy(map.uses, (u) => u.pin), [map]), bad = useMemo(() => conflicts(map.uses), [map]);
  const kinds = useMemo(() => [...new Set(map.pins.flatMap(families))], [map]);
  const list = map.pins.filter((p) => (!used || uses.has(p.id)) && (!only || families(p).includes(only)) && [p.id, p.chip, ...p.names, ...p.functions].some((x) => x.toLowerCase().includes(q.toLowerCase())));
  return (
    <>
      <div className="phead"><b>{t('pins')}</b><span className="dim">{own ? 'Raspberry Pi Pico' : details?.name}</span></div>
      {!map.pins.length ? <p className="pad dim">{details ? t('noPins') : t('needBoard')}</p> : <>
        <div className="pad col"><input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('findPin')} />
          <label><input type="checkbox" checked={used} onChange={(e) => setUsed(e.target.checked)} />{t('onlyUsed')}</label>
          <div className="legend">{kinds.map((k) => <button key={k} className={only === k ? 'on' : ''} onClick={() => setOnly(only === k ? '' : k)}><i style={{ background: KIND[k] }} />{k}</button>)}</div></div>
        <div className="scroll">
          {[...bad].map(([pin, u]) => <div key={pin} className="warnbox"><Icon name="warn" size={16} /><span><b>{pinLabel(map.pins.find((p) => p.id === pin)!)}</b> {t('pinConflict')}: {[...new Set(u.map((x) => x.as))].join(', ')}</span></div>)}
          {list.map((p) => <div key={p.id} className={uses.has(p.id) ? 'pin used' : 'pin'}>
            <b>{pinLabel(p)}</b><span className="dim">{p.chip !== p.id && p.chip}</span>
            <div className="tags">{p.functions.map((f) => <i key={f} style={{ borderColor: KIND[family(f)] ?? 'var(--line)' }}>{f}</i>)}{p.names.filter((n) => n !== pinLabel(p) && !p.functions.includes(n)).map((n) => <i key={n}>{n}</i>)}</div>
            {uses.get(p.id)?.map((u, i) => <button key={i} className="use" onClick={() => openFile(u.file, u.line)}>{u.as} · {u.file.split(/[\\/]/).pop()}:{u.line}</button>)}
            {sketch && <button className="add" title={t('pinCode')} aria-label={`${t('pinCode')}: ${pinLabel(p)}`} aria-expanded={form === p.id} onClick={() => setForm(form === p.id ? '' : p.id)}>+</button>}
            {form === p.id && <PinForm pin={p} close={() => setForm('')} />}
          </div>)}
        </div></>}
    </>
  );
}

// ---- simulator and tests ---------------------------------------------------
/** Connects two pins, as a wire on a real board would. */
function Wires() {
  const { pins, wires } = useSim(), [a, setA] = useState(''), [b, setB] = useState(''), list = (v: string, set: (x: string) => void, label: string) => <select aria-label={label} value={v} onChange={(e) => set(e.target.value)}><option value="">{label}</option>{pins.map((p, i) => <option key={i} value={i}>{p.name}</option>)}</select>;
  return <details><summary>{t('wire')}{wires.length > 0 && <em> {wires.length}</em>}</summary><p className="dim">{t('wireHelp')}</p>
    {wires.map(([x, y], i) => <div key={i} className="rowx"><span>{pins[x]?.name} ↔ {pins[y]?.name}</span><button className="ib" title={t('wireOff')} aria-label={t('wireOff')} onClick={() => setWires(wires.filter((_, k) => k !== i))}><Icon name="close" size={13} /></button></div>)}
    <div className="rowx nowrap">{list(a, setA, t('wireFrom'))}{list(b, setB, t('wireTo'))}<button className="btn" disabled={!a || !b || a === b} onClick={() => { setWires([...wires.filter(([x, y]) => !(x === Number(a) && y === Number(b)) && !(x === Number(b) && y === Number(a))), [Number(a), Number(b)]]); setA(''); setB(''); }}>{t('wireAdd')}</button></div></details>;
}
export function Lab() {
  const s = useSim(), { sketch, busy, details, python } = useStore();
  const [name, setName] = useState(''), [open, setOpen] = useState(false);
  const ok = canSimulate();
  const add = () => guard(async () => { const f = await call('tests.create', sketch!, name.trim()); setName(''); setOpen(false); await loadTests(); await openFile(f); });
  const on = s.state !== 'off';
  return (
    <>
      <div className="phead"><b>{t('lab')}</b></div>
      <div className="scroll">
        <div className="group">{t('simulator')}</div>
        <div className="pad col">
          {!ok && <p className="dim">{details ? t('simOnly') : t('needBoard')}</p>}
          <div className="rowx">
            {!on || s.remote ? <button className="btn main" disabled={!sketch || !ok || !!busy || s.remote} onClick={() => guard(() => startSim())}><Icon name="play" size={15} />{t(python ? 'simulate' : 'simStart')}</button> : <>
              <button className="btn main" onClick={pauseSim}><Icon name={s.state === 'running' ? 'pause' : 'play'} size={15} />{s.state === 'running' ? t('pause') : t('resume')}</button>
              <button className="btn" onClick={stopSim}><Icon name="stop" size={15} />{t('cancel')}</button></>}
            <select aria-label={t('rate')} value={s.wanted} onChange={(e) => setSpeed(Number(e.target.value))}>{[0.01, 0.1, 0.5, 1, 2].map((x) => <option key={x} value={x}>×{x}</option>)}</select>
          </div>
          {!on && s.eeprom && <button className="btn small" title={t('eepromHelp')} onClick={clearEeprom}>{t('eepromClear')}</button>}
          {on && <span className="dim">{(s.ms / 1000).toFixed(2)} s · ×{s.speed.toFixed(2)}</span>}
        </div>
        {on && s.pins.length > 0 && <div className="pad col">
          <div className="leds">{s.pins.map((p, i) => <button key={i} disabled={p.mode === 'out'} title={p.mode === 'out' ? `${t('outPin')} ${percent(Math.round(p.duty * 100))}` : t('inPin')} className={p.mode === 'out' ? 'led' : 'led in'} onClick={() => setInput(i, !p.level)}>
            <i style={{ opacity: p.mode === 'out' ? 0.15 + 0.85 * p.duty : p.level ? 1 : 0.15 }} />{p.name}</button>)}</div>
          {s.volts.map((v, i) => <label key={i} className="volt"><span>{s.analog.names[i]}</span><input type="range" min={0} max={s.analog.volts} step={0.01} value={v} onChange={(e) => setVolts(i, Number(e.target.value))} /><em>{v.toFixed(2)} V</em></label>)}
          <Wires />
        </div>}
        {!python && <><div className="group">{t('tests')}</div>
        <div className="pad col">
          <p className="dim">{t('testHelp')}</p>
          <div className="rowx"><button className="btn main" disabled={!s.tests.length || s.testing || !!busy} onClick={() => runTests(s.tests)}><Icon name="play" size={15} />{t('testAll')}</button><button className="btn" disabled={!sketch} onClick={() => setOpen(!open)}>{t('testAdd')}</button></div>
          {open && <div className="rowx"><input autoFocus value={name} placeholder={t('testName')} onChange={(e) => setName(e.target.value.replace(/[^\w-]/g, ''))} onKeyDown={(e) => { if (e.key === 'Enter' && name) void add(); }} /><button className="btn" disabled={!name} onClick={add}>{t('ok')}</button></div>}
        </div></>}
        {s.tests.map((n) => { const r = s.runs[n], fails = r?.results.filter((x) => !x.ok).length ?? 0; const good = r?.state === 'done' && !fails; return (
          <div key={n} className="trun">
            <div className="thead"><button onClick={() => sketch && openFile(`${sketch}${sketch.includes('\\') ? '\\' : '/'}tests/${n}/${n}.ino`)}><b>{n}</b></button>
              <span className={good ? 'good' : r?.state === 'error' || fails ? 'err' : 'dim'}>{!r ? '' : r.state === 'done' ? `${r.results.length - fails}/${r.results.length}` : r.state === 'error' ? t('failed2') : t(r.state === 'building' ? 'building' : r.state === 'running' ? 'running' : 'waiting')}</span>
              <button className="ib" title={t('testRun')} aria-label={t('testRun')} disabled={s.testing} onClick={() => runTests([n])}><Icon name="play" size={14} /></button></div>
            {r?.error && <pre className="err wrap">{r.error}</pre>}
            {r?.results.map((x, i) => <div key={i} className="tres"><span className={x.ok ? 'good' : 'err'}><Icon name={x.ok ? 'check' : 'error'} size={14} /></span><span>{x.name}</span><em>{x.ms !== undefined && `${x.ms.toFixed(2)} ms`}</em>
              {x.details.map((d, j) => <button key={j} className="use err" onClick={() => r.file && openFile(r.file, d.line)}>{d.text}{d.line ? ` (${t('line')} ${d.line})` : ''}</button>)}</div>)}
          </div>); })}
        <Battery />
      </div>
    </>
  );
}

// ---- board card ------------------------------------------------------------
/** Schematic drawing made from the pin data; it is not a scale drawing of the board. */
function Chip({ pins, uses, bad }: { pins: Pin[]; uses: Map<string, PinUse[]>; bad: Map<string, PinUse[]> }) {
  const sim = useSim(), { details } = useStore();
  const shown = pins.length > 44 ? pins.filter((p) => uses.has(p.id)) : pins;
  const half = Math.ceil(shown.length / 2), rows = Math.max(half, 5), h = rows * 17 + 26;
  const mcu = details?.properties['build.mcu'] ?? '';
  const side = (p: Pin, i: number, left: boolean) => {
    const y = 20 + (left ? i : half - 1 - (i - half)) * 17, used = uses.has(p.id), live = sim.state !== 'off' ? sim.pins.find((x) => x.name === pinLabel(p) || x.name === 'GP' + p.id || x.name === 'D' + p.id) : undefined;
    const color = bad.has(p.id) ? 'var(--bad)' : used ? 'var(--accent)' : 'var(--line)';
    return <g key={p.id}><title>{[pinLabel(p), p.chip, ...p.names, ...p.functions].filter(Boolean).join(' · ')}</title>
      <rect x={left ? 62 : 206} y={y - 5} width={12} height={10} rx={2} fill={color} />
      {live && <circle cx={left ? 82 : 198} cy={y} r={4} fill="var(--live)" opacity={live.mode === 'out' ? 0.12 + 0.88 * live.duty : live.level ? 0.8 : 0.12} />}
      <text x={left ? 56 : 224} y={y + 4} textAnchor={left ? 'end' : 'start'} fill={used ? 'var(--ink)' : 'var(--dim)'} fontWeight={used ? 600 : 400}>{pinLabel(p)}</text>
      {families(p).slice(0, 3).map((k, j) => <rect key={k} x={left ? 18 - j * 6 : 260 + j * 6} y={y - 5} width={4} height={10} rx={1} fill={KIND[k]} opacity={used ? 1 : 0.55} />)}</g>;
  };
  return (
    <svg className="chip" viewBox={`0 0 280 ${h}`} role="img" aria-label={details?.name}>
      <rect x="74" y="6" width="132" height={h - 12} rx="9" fill="var(--board)" stroke="var(--accent)" strokeOpacity=".5" />
      <circle cx="86" cy="18" r="3" fill="var(--accent)" opacity=".6" />
      <rect x="104" y={h / 2 - 30} width="72" height="60" rx="4" fill="var(--bg)" stroke="var(--line)" />
      <text x="140" y={h / 2 + 4} textAnchor="middle" className="mcu">{mcu.replace(/^cortex-/i, 'Cortex-').slice(0, 14)}</text>
      {shown.map((p, i) => side(p, i, i < half))}
    </svg>
  );
}
export function BoardCard() {
  const { details, result, port, serial, python, pyRunning, busy } = useStore(), { map, state, pins } = useSim();
  const uses = useMemo(() => Map.groupBy(map.uses, (u) => u.pin), [map]), bad = useMemo(() => conflicts(map.uses), [map]);
  // In a MicroPython project the selected Arduino board plays no part.
  if (python) return <div className="card"><h2>MicroPython</h2><p className="dim">{state !== 'off' ? `${t('simulator')}: Raspberry Pi Pico` : port || t('noPort')}</p>
    {pins.some((p) => p.mode === 'out') && <div className="leds">{pins.filter((p) => p.mode === 'out').map((p) => <span key={p.name} className="led"><i style={{ opacity: 0.15 + 0.85 * p.duty }} />{p.name}</span>)}</div>}
    <dl><dt>{t('port')}</dt><dd>{port || t('noPort')}</dd><dt>{t('monitor')}</dt><dd>{state !== 'off' ? t('simulator') : serial.open ? serial.path : t('closed')}</dd></dl>
    <button className="btn" disabled={!!busy || pyRunning} onClick={() => useStore.setState({ pyInstall: true })}>{t('pyInstall')}</button></div>;
  if (!details) return <div className="card empty"><Icon name="boards" size={42} /><p className="dim">{t('cardEmpty')}</p><button className="btn main" onClick={() => useStore.setState({ picker: true })}>{t('selectBoard')}</button></div>;
  const max = Number(details.properties['upload.maximum_size']) || 0, ram = Number(details.properties['upload.maximum_data_size']) || 0;
  const row = (label: string, name: string, limit: number) => { const s = result?.sections.find((x) => x.name === name), m = s?.max || limit, pct = s && m ? (100 * s.size) / m : 0; return <div className="gauge"><span>{label}</span><div className="bar"><i className={pct > 90 ? 'bad' : pct > 75 ? 'mid' : ''} style={{ width: `${Math.min(100, pct)}%` }} /></div><em>{s ? `${kb(s.size)} / ${kb(m)}` : m ? kb(m) : '—'}</em></div>; };
  return (
    <div className="card">
      <h2>{details.name}</h2>
      <p className="dim">{[details.properties['build.mcu'], details.properties['build.f_cpu'] && `${parseInt(details.properties['build.f_cpu']) / 1e6} MHz`].filter(Boolean).join(' · ')}</p>
      {map.pins.length > 0 && <button className="plain0" title={t('pins')} onClick={() => useStore.setState({ panel: 'pins' })}><Chip pins={map.pins} uses={uses} bad={bad} /></button>}
      {bad.size > 0 && <div className="warnbox"><Icon name="warn" size={16} /><span>{bad.size} {t('conflictCount')}</span></div>}
      {row('Flash', 'text', max)}{row('RAM', 'data', ram)}
      <dl><dt>{t('usedPins')}</dt><dd>{uses.size}</dd><dt>{t('port')}</dt><dd>{port || t('noPort')}</dd><dt>{t('monitor')}</dt><dd>{state !== 'off' ? t('simulator') : serial.open ? serial.path : t('closed')}</dd></dl>
    </div>
  );
}
