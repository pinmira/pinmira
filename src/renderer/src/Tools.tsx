import { useState } from 'react';
import { life, type Phase } from '../../shared/battery';
import type { Pin } from '../../shared/pins';
import { addPin, freeName, goodName, limited, type Role } from '../../shared/pincode';
import { replaceText } from './Editor';
import { percent, t } from './i18n';
import { mainFile } from './python';
import { openFile, toast, useStore } from './store';

/** The file that holds setup(), or the main file of a MicroPython project. */
function target(): string | undefined {
  const { tree, sketch, python } = useStore.getState(); if (python) return mainFile();
  const name = sketch?.split(/[\\/]/).pop()?.toLowerCase(), all = tree.filter((f) => !f.dir && /\.(ino|pde)$/i.test(f.name)); return (all.find((f) => f.name.toLowerCase().replace(/\.\w+$/, '') === name) ?? all[0])?.path;
}
const ROLES: [Role, 'roleOut' | 'roleButton' | 'roleIn' | 'roleAnalog' | 'rolePwm'][] = [['out', 'roleOut'], ['button', 'roleButton'], ['in', 'roleIn'], ['analog', 'roleAnalog'], ['pwm', 'rolePwm']];
/** What the program calls the pin: 13, A0, PA9. */
const codeName = (p: Pin, role: Role) => (role === 'analog' && p.names.find((n) => /^A\d+$/.test(n))) || p.id;

export function PinForm({ pin, close }: { pin: Pin; close: () => void }) {
  const python = useStore((s) => s.python), tabs = useStore((s) => s.tabs), file = target(), text = tabs.find((x) => x.path === file)?.text ?? '';
  const mcu = useStore((s) => (s.python ? '' : (s.details?.properties['build.mcu'] ?? '').toLowerCase())), few = limited(pin, mcu), can = (r: Role) => (few ? few.includes(r) : (r === 'analog' ? pin.functions.some((f) => /^ADC/.test(f)) || pin.names.some((n) => /^A\d+$/.test(n)) : r === 'pwm' ? !pin.functions.length || pin.functions.some((f) => /^PWM|TIM\d/.test(f)) : true));
  const roles = ROLES.filter(([r]) => can(r)), [role, setRole] = useState<Role>(few?.[0] ?? 'out'), [own, setOwn] = useState<string>(), name = own ?? freeName(text, role, python), good = goodName(text, name, python), [done, setDone] = useState('');
  const add = async () => {
    if (!file || !good) return; await openFile(file); const now = useStore.getState().tabs.find((x) => x.path === file)?.text; if (now === undefined || !goodName(now, name, python)) { toast(t('pinNameBad'), true); return; }
    const r = addPin(now, { pin: codeName(pin, role), name, role, python }); replaceText(file, r.text); await openFile(file, r.line); setDone(r.use); setOwn(undefined);
  };
  return <form className="pinform" onSubmit={(e) => { e.preventDefault(); void add(); }}>
    <label className="col"><span className="dim">{t('pinRole')}</span><select autoFocus value={role} onChange={(e) => { setRole(e.target.value as Role); setDone(''); }}>{roles.map(([r, k]) => <option key={r} value={r}>{t(k)}</option>)}</select></label>
    <label className="col"><span className="dim">{t('pinName')}</span><input value={name} spellCheck={false} onChange={(e) => setOwn(e.target.value)} /></label>
    {few && <span className="dim">{t('pinInput')}</span>}{!good && <span className="err">{t('pinNameBad')}</span>}{done && <span>{t('pinAdded')}: <code>{done}</code></span>}
    <div className="rowx"><button className="btn main" disabled={!good || !file}>{t('pinCode')}</button><button type="button" className="btn" onClick={close}>{t('close')}</button></div></form>;
}

const COLOR = ['#d9824a', '#5aa9e6', '#74c476', '#c58bf2', '#e6c34a', '#f28ba8'];
/** Numbers are kept as text while they are typed; a comma counts as a point. */
const num = (s: string) => (s.trim() ? Number(s.trim().replace(',', '.')) : NaN);
export function Battery() {
  const [b, setB] = useState({ capacity: '2000', usable: '80', loss: '1' }), [phases, setPhases] = useState([{ name: t('phaseOn'), current: '20', seconds: '1' }, { name: t('phaseSleep'), current: '0.05', seconds: '600' }]);
  const list: Phase[] = phases.map((p) => ({ name: p.name, current: num(p.current), seconds: num(p.seconds) })), r = life({ capacity: num(b.capacity), usable: num(b.usable), loss: num(b.loss), phases: list });
  const set = (i: number, k: 'name' | 'current' | 'seconds', v: string) => setPhases(phases.map((p, j) => (j === i ? { ...p, [k]: v } : p))), box = (k: 'capacity' | 'usable' | 'loss', label: string) => <label className="col"><span className="dim">{label}</span><input inputMode="decimal" value={b[k]} onChange={(e) => setB({ ...b, [k]: e.target.value })} /></label>;
  const nice = (h: number) => (h < 48 ? `${h.toFixed(h < 10 ? 1 : 0)} ${t('hours2')}` : h < 24 * 730 ? `${Math.round(h / 24)} ${t('days2')}` : `${(h / 24 / 365).toFixed(1)} ${t('years2')}`), names = [...phases.map((p) => p.name || '–'), t('ownLoss')];
  return <details className="sec"><summary>{t('battery')}</summary><div className="pad col battery"><p className="dim">{t('batteryHelp')}</p>
    <div className="three">{box('capacity', t('capacity'))}{box('usable', t('usable'))}{box('loss', t('selfLoss'))}</div>
    {phases.map((p, i) => <div key={i} className="phase" style={{ borderColor: COLOR[i % COLOR.length] }}><div className="rowx nowrap"><input value={p.name} aria-label={t('phaseName')} placeholder={t('phaseName')} onChange={(e) => set(i, 'name', e.target.value)} />{phases.length > 1 && <button className="ib" title={t('remove')} aria-label={t('remove')} onClick={() => setPhases(phases.filter((_, j) => j !== i))}>×</button>}</div>
      <div className="two"><label className="col"><span className="dim">{t('phaseCurrent')}</span><input inputMode="decimal" value={p.current} onChange={(e) => set(i, 'current', e.target.value)} /></label><label className="col"><span className="dim">{t('phaseTime')}</span><input inputMode="decimal" value={p.seconds} onChange={(e) => set(i, 'seconds', e.target.value)} /></label></div></div>)}
    {phases.length < COLOR.length && <button className="btn small" onClick={() => setPhases([...phases, { name: '', current: '', seconds: '' }])}>{t('phaseAdd')}</button>}
    {r ? <><div className="life"><span className="dim">{t('lasts')}</span><b>≈ {nice(r.hours)}</b><span className="dim">{t('meanCurrent')}: {r.average >= 1 ? r.average.toFixed(2) : r.average.toPrecision(3)} mA</span></div>
      <div className="batbar" role="img" aria-label={names.map((n, i) => `${n} ${percent(Math.round(r.shares[i] * 100))}`).join(', ')}>{r.shares.map((s, i) => <i key={i} style={{ width: `${s * 100}%`, background: i < phases.length ? COLOR[i % COLOR.length] : 'var(--dim)' }} />)}</div>
      <div className="batlist">{r.shares.map((s, i) => <span key={i}><i style={{ background: i < phases.length ? COLOR[i % COLOR.length] : 'var(--dim)' }} />{names[i]} {percent(Math.round(s * 100))}</span>)}</div><p className="dim">{t('batteryLimit')}</p></> : <p className="err">{t('batteryBad')}</p>}
  </div></details>;
}
