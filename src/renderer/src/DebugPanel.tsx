import { useState } from 'react';
import type { ChipRegister } from '../../shared/api';
import { addWatch, assign, debugCommand, openChip, removeWatch, selectFrame, setCondition, showMemory, startDebug, stopDebug, stopOnChange, togglePoint, useDebug } from './debug';
import { cap, errorText, t } from './i18n';
import { Icon, type IconName } from './icons';
import { canSimulate } from './sim';
import { openFile, useStore } from './store';

const hex = (n: number, digits: number) => '0x' + n.toString(16).toUpperCase().padStart(digits, '0');
/** A value that can be changed: a click turns it into a field. */
function Value({ name, value }: { name: string; value: string }) {
  const [edit, setEdit] = useState<string>(), can = /^(-?[\d.]|true|false|0x)/.test(value) && value.length < 40;
  if (edit === undefined) return can ? <button className="val" title={t('changeValue')} onClick={() => setEdit(value.split(' ')[0])}>{value}</button> : <>{value}</>;
  return <input className="valedit" autoFocus aria-label={name} value={edit} onFocus={(e) => e.target.select()} onChange={(e) => setEdit(e.target.value)} onBlur={() => setEdit(undefined)} onKeyDown={(e) => { if (e.key === 'Escape') setEdit(undefined); if (e.key === 'Enter') { setEdit(undefined); void assign(name, edit); } }} />;
}
function Register({ r, was, chip }: { r: ChipRegister; was?: number; chip: string }) {
  const [open, setOpen] = useState(false), changed = was !== undefined && r.value !== undefined && was !== r.value;
  return <div className={changed ? 'reg changed' : 'reg'}>
    <div className="regline"><button className="regname" aria-expanded={open} title={r.description} onClick={() => setOpen(!open)}><Icon name={open ? 'down' : 'right'} size={12} />{r.name}</button>
      {r.value !== undefined ? <code title={String(r.value)}>{hex(r.value, r.bits / 4)}</code> : r.skip === 'read' && !r.failed ? <button className="link" title={t('regReadHelp')} onClick={() => void openChip(chip, r.name)}>{t('regRead')}</button> : <span className="dim">{t(r.skip === 'write' ? 'regWrite' : 'regFailed')}</span>}</div>
    {open && <div className="regbits"><p className="dim">{hex(r.address, 8)}{r.description ? ` · ${r.description}` : ''}</p>{r.fields.map((f) => <div key={f.name + f.low} title={f.description}><span>{f.name}<i className="dim"> {f.width > 1 ? `${f.low + f.width - 1}:${f.low}` : f.low}</i></span><em>{f.value ?? ''}{f.meaning ? ` · ${f.meaning}` : ''}</em></div>)}</div>}
  </div>;
}
function Memory() {
  const m = useDebug((d) => d.memory), [w, setW] = useState(''), rows = m ? Array.from({ length: Math.ceil(m.bytes.length / 8) }, (_, i) => m.bytes.slice(i * 8, i * 8 + 8)) : [];
  return <><div className="pad"><input value={w} placeholder={t('memoryAdd')} aria-label={t('memoryView')} onChange={(e) => setW(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') void showMemory(w); }} /></div>
    {m?.error && <p className="pad err">{m.error}</p>}
    {!!rows.length && <pre className="mem">{rows.map((r, i) => `${(m!.address + i * 8).toString(16).padStart(8, '0')} ${[...r].map((b) => b.toString(16).padStart(2, '0')).join(' ').padEnd(23)} ${[...r].map((b) => (b > 31 && b < 127 ? String.fromCharCode(b) : '·')).join('')}`).join('\n')}</pre>}</>;
}
function Chips() {
  const { chips, chip, open } = useDebug(), [q, setQ] = useState(''), list = chips?.filter((c) => (c.name + ' ' + c.description).toLowerCase().includes(q.trim().toLowerCase())) ?? [];
  if (!chips) return <p className="pad dim">{errorText('NOT_PAUSED')}</p>;
  if (!chips.length) return <p className="pad dim">{t('noChips')}</p>;
  return <><div className="pad"><input value={q} placeholder={t('chipsFind')} aria-label={t('chipsFind')} onChange={(e) => setQ(e.target.value)} /></div>
    {list.map((c) => <div key={c.name}><button className={chip === c.name ? 'hit on' : 'hit'} aria-expanded={chip === c.name} title={c.description} onClick={() => void openChip(chip === c.name ? undefined : c.name)}>{c.name}</button>{chip === c.name && open?.registers.map((r) => <Register key={r.name + r.address} r={r} was={open.before[r.name]} chip={c.name} />)}</div>)}</>;
}

export function DebugPanel() {
  const d = useDebug(), { sketch, busy, details, fqbn } = useStore();
  const [w, setW] = useState(''), [chg, setChg] = useState(''), [cond, setCond] = useState<{ at: string; text: string }>();
  const key = (icon: IconName, label: string, act: () => void, on: boolean) => <button className="ib big" title={label} aria-label={label} disabled={!on} onClick={act}><Icon name={icon} size={19} /></button>;
  const paused = d.status === 'paused', off = d.status === 'off', hard = (off || d.mode === 'hardware') && !!details && !/^arduino:avr:/.test(fqbn ?? '');
  const table = (list?: { name: string; value: string }[], edit = false) => <div className="vars">{list?.map((v, i) => <div key={v.name + i} title={v.value}><span>{v.name}</span><em>{v.value === '<optimized out>' ? <i className="dim">{t('optimizedOut')}</i> : edit ? <Value name={v.name} value={v.value} /> : v.value}</em></div>)}</div>;
  return (
    <>
      <div className="phead"><b>{t('debug')}</b><span className="dim">{off ? '' : cap(t(d.status === 'paused' ? 'paused' : d.status === 'running' ? 'running' : 'starting'))}</span></div>
      <div className="scroll">
        {off ? <div className="pad col">
          <p className="dim">{t('debugHelp')}</p>
          <button className="btn main" disabled={!sketch || !!busy || !canSimulate()} onClick={() => startDebug('sim')}><Icon name="lab" size={15} />{t('debugSim')}</button>
          <button className="btn main" disabled={!sketch || !!busy || !details} onClick={() => startDebug('hardware')}><Icon name="bug" size={15} />{t('debugBoard')}</button>
          <details><summary className="nopad">{t('advanced')}</summary><label className="col"><span className="dim">{t('externalServer')}</span><input value={d.external} placeholder="localhost:3333" onChange={(e) => useDebug.setState({ external: e.target.value })} /></label></details>
          {d.reason && d.log && <details><summary className="nopad">{t('debugLog')}</summary><pre className="wrap">{d.log.slice(-3000)}</pre></details>}
        </div> : <div className="dbar">
          {d.status === 'running' ? key('pause', t('pause'), () => void debugCommand('pause'), true) : key('play', t('resume'), () => void debugCommand('continue'), paused)}
          {key('over', t('stepOver'), () => void debugCommand('next'), paused)}{key('into', t('stepInto'), () => void debugCommand('step'), paused)}
          {key('out', t('stepOut'), () => void debugCommand('finish'), paused)}{key('stop', t('cancel'), () => void stopDebug(), true)}
        </div>}
        {!off && <>
          {d.signal && d.signal !== 'Interrupt' && <div className="warnbox"><Icon name="warn" size={16} /><span>{d.signal}</span></div>}
          {d.change && <div className="warnbox ok"><Icon name="wave" size={16} /><span>{d.change.name}: {d.change.before} → {d.change.now}</span></div>}
          <div className="group">{t('variables')}</div>{table(d.variables, paused && d.mode === 'hardware')}{paused && !d.variables?.length && <p className="pad dim">{t('noVars')}</p>}
          {d.mode === 'sim' && !!d.globals?.length && <><div className="group">{t('globals')}</div>{table(d.globals)}</>}
          {d.mode === 'sim' && !!d.others?.length && <details className="sec"><summary>{t('coreVars')}</summary>{table(d.others)}</details>}
          {d.mode === 'hardware' && <><div className="group">{t('watch2')}</div>
            <div className="vars">{d.watches.map((x) => <div key={x.text}><span>{x.text}</span><em className={x.error ? 'err' : ''}>{x.value}</em><button className="x" aria-label={t('remove')} onClick={() => removeWatch(x.text)}><Icon name="close" size={12} /></button></div>)}</div>
            <div className="pad"><input value={w} placeholder={t('watchAdd')} onChange={(e) => setW(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') { addWatch(w); setW(''); } }} /></div></>}
          <div className="group">{t('stack')}</div>
          {d.frames?.map((f) => <button key={f.level} className={f.level === d.frame ? 'hit on' : 'hit'} onClick={() => void selectFrame(f.level)}>{f.name}{f.line ? `  ${f.file.split(/[\\/]/).pop()}:${f.line}` : `  ${f.address}`}</button>)}
          <details className="sec"><summary>{t('registers')}</summary>{table(d.registers)}</details>
          {d.mode === 'hardware' && <><details className="sec"><summary>{t('chips')}</summary><Chips /></details><details className="sec"><summary>{t('memoryView')}</summary><Memory /></details></>}</>}
        <div className="group">{t('breakpoints')}</div>
        {!d.points.length && <p className="pad dim">{t('pointHelp')}</p>}
        {d.points.map((p) => <div key={p.file + p.line}><div className="bp"><i /><button onClick={() => openFile(p.file, p.line)}>{p.file.split(/[\\/]/).pop()}:{p.line}</button>{hard && <button className="link" onClick={() => setCond({ at: p.file + p.line, text: p.condition ?? '' })}>{p.condition ?? t('condition')}</button>}<button className="x" aria-label={t('remove')} onClick={() => togglePoint(p.file, p.line)}><Icon name="close" size={12} /></button></div>
          {cond?.at === p.file + p.line && <div className="pad"><input autoFocus value={cond.text} placeholder={t('conditionAdd')} aria-label={t('condition')} onChange={(e) => setCond({ ...cond, text: e.target.value })} onBlur={() => setCond(undefined)} onKeyDown={(e) => { if (e.key === 'Escape') setCond(undefined); if (e.key === 'Enter') { setCondition(p.file, p.line, cond.text); setCond(undefined); } }} /></div>}</div>)}
        {hard && <><div className="group">{t('changes')}</div>
          {d.changes.map((x) => <div key={x} className="bp"><i className="eye" /><span>{x}</span><button className="x" aria-label={t('remove')} onClick={() => stopOnChange(x, false)}><Icon name="close" size={12} /></button></div>)}
          <div className="pad"><input value={chg} placeholder={t('changesAdd')} aria-label={t('changes')} onChange={(e) => setChg(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') { stopOnChange(chg, true); setChg(''); } }} /></div></>}
      </div>
    </>
  );
}
