import { useEffect, useMemo, useState } from 'react';
import { CATEGORIES, fits, tooHigh, fold, type Example } from '../../shared/examples';
import { t, type Key } from './i18n';
import { Icon } from './icons';
import { call, guard, openExample, openSketch, useStore } from './store';

const useExamples = () => { const [list, setList] = useState<Example[]>([]), language = useStore((s) => s.settings?.language); useEffect(() => { void guard(async () => setList(await call('fs.examples'))); }, [language]); return list; };
/** A few to start with; the panel has all of them. */
export function StartExamples() {
  const list = useExamples(), first = ['01-01-blink', '02-01-button', '03-02-plot', '01-06-choices', '05-01-temperature', '09-01-traffic'];
  return <><h3>{t('startWith')}</h3><div className="rowx">{list.filter((x) => first.includes(x.id)).map((x) => <button key={x.id} className="btn" title={x.about} onClick={() => openExample(x.id)}>{x.title}</button>)}<button className="btn" onClick={() => useStore.setState({ panel: 'examples' })}>{t('allExamples')} ({list.length})</button></div></>;
}
export function ExamplesPanel() {
  const { fqbn, details, engine, result } = useStore(), list = useExamples(), [q, setQ] = useState(''), [mine, setMine] = useState(true), [open, setOpen] = useState<string>(), [cat, setCat] = useState<string>(), [libs, setLibs] = useState<{ name: string; board: boolean; examples: string[] }[]>([]), [own, setOwn] = useState<{ name: string; path: string; changed: number }[]>([]);
  useEffect(() => { if (engine.status === 'ready') call('libs.examples', fqbn).then(setLibs, () => setLibs([])); }, [fqbn, engine.status, result]);
  useEffect(() => { call('fs.sketchbook').then(setOwn, () => {}); }, []);
  const [have, setHave] = useState<Set<string>>(new Set()), [busy, setBusy] = useState(false), loadHave = () => call('libs.installed').then((l) => setHave(new Set(l.map((x) => x.name))), () => {});
  useEffect(() => { if (engine.status === 'ready') void loadHave(); }, [engine.status]);
  const add = async (l: string) => { setBusy(true); await guard(() => call('libs.install', l, '')); await loadHave(); setBusy(false); };
  const s = fold(q.trim()), shown = useMemo(() => list.filter((x) => (!mine || fits(x.boards, fqbn, details?.properties)) && (!s || [x.title, x.about, x.parts, x.lib, ...x.files.map((f) => f.text)].some((y) => fold(y).includes(s)))), [list, mine, fqbn, details, s]);
  const found = libs.map((l) => ({ ...l, examples: l.examples.filter((x) => !s || fold(`${l.name} ${x.split(/[\\/]/).pop()}`).includes(s)) })).filter((l) => l.examples.length);
  const card = (x: Example) => <div key={x.id} className="exrow"><button className="exhead" aria-expanded={open === x.id} onClick={() => setOpen(open === x.id ? undefined : x.id)}><Icon name={open === x.id ? 'down' : 'right'} size={12} /><span>{x.title}</span>{!fits(x.boards, fqbn, details?.properties) && <em>{x.boards.join(', ')}</em>}</button>
    {open === x.id && <div className="exbody"><p>{x.about}</p>{x.parts && <p><b>{t('exParts')}</b> {x.parts}</p>}{x.wiring && <p><b>{t('exWiring')}</b> {x.wiring}</p>}{tooHigh(x, fqbn, details?.properties) && <p className="warnbox flat">{t('exHigh')}</p>}{x.lib && <p><b>{t('exLib')}</b> {x.lib} {x.lib.split(',').map((l) => l.trim()).filter((l) => !have.has(l)).map((l) => <button key={l} className="btn small" disabled={busy} onClick={() => add(l)}>{l}: {t('install')}</button>)}</p>}<p className="extry"><b>{t('exTry')}</b> {x.try}</p><button className="btn main" onClick={() => openExample(x.id)}>{t('exOpen')}</button></div>}</div>;
  const group = (l: { name: string; examples: string[] }) => <details key={l.name} className="sec" open={!!s || undefined}><summary>{l.name}<em>{l.examples.length}</em></summary>{l.examples.map((x) => <button key={x} className="hit" title={x} onClick={() => openExample(x)}>{x.split(/[\\/]/).pop()}</button>)}</details>;
  return (
    <>
      <div className="phead"><b>{t('examples')}</b><span><em className="dim">{shown.length}</em></span></div>
      <div className="pad col"><input value={q} placeholder={t('exFind')} onChange={(e) => setQ(e.target.value)} />{fqbn && <label><input type="checkbox" checked={mine} onChange={(e) => setMine(e.target.checked)} />{t('exMine')}</label>}</div>
      <div className="scroll">
        {CATEGORIES.map((c) => { const l = shown.filter((x) => x.cat === c); return l.length ? <div key={c}><button className="group excat" aria-expanded={!!s || cat === c} onClick={() => setCat(cat === c ? undefined : c)}><Icon name={s || cat === c ? 'down' : 'right'} size={12} />{t(`ex_${c}` as Key)}<em>{l.length}</em></button>{(s || cat === c) && l.map(card)}</div> : null; })}
        {found.some((l) => l.board) && <><div className="group">{t('exBoard')}</div>{found.filter((l) => l.board).map(group)}</>}
        {found.some((l) => !l.board) && <><div className="group">{t('exLibs')}</div>{found.filter((l) => !l.board).map(group)}</>}
        {own.length > 0 && <><div className="group">{t('sketchbook')}</div>{own.filter((x) => !s || fold(x.name).includes(s)).slice(0, 100).map((x) => <button key={x.path} className="hit" title={x.path} onClick={() => openSketch(x.path)}>{x.name}</button>)}</>}
        {!shown.length && !found.length && <p className="pad dim">{t('noResults')}</p>}
      </div>
    </>
  );
}
