import { useEffect, useState, type PointerEvent as P, type ReactNode } from 'react';
import { createRoot } from 'react-dom/client';
import { CopyOutput, Monitor, Output, Plotter, Problems, useProblems } from './Bottom';
import { useIntel } from './intel';
import { EditorArea } from './Editor';
import { t, type Key } from './i18n';
import { Icon, type IconName } from './icons';
import { keysOf, listen } from './keys';
import { DebugPanel } from './DebugPanel';
import { ExamplesPanel, StartExamples } from './Examples';
import { GitPanel } from './Git';
import { LearnPanel } from './Learn';
import { BoardCard, Lab, Pins } from './Lab';
import { BoardPicker, newPython, newSketch, openDialog, PANELS, SETTINGS } from './Panels';
import { PythonInstall, PythonPackages } from './PythonView';
import { startSim, stopSim, useSim } from './sim';
import { build, call, guard, openSketch, saveSettings, start, upload, useStore, type Bottom, type Panel } from './store';
import './style.css';

/** Drag handle; reports the change in pixels. */
function drag(e: P, move: (dx: number, dy: number) => void) {
  const x = e.clientX, y = e.clientY, el = e.currentTarget as HTMLElement;
  el.setPointerCapture(e.pointerId);
  const f = (m: globalThis.PointerEvent) => move(m.clientX - x, m.clientY - y);
  el.addEventListener('pointermove', f);
  el.addEventListener('pointerup', () => el.removeEventListener('pointermove', f), { once: true });
}
const TABS: [Bottom, Key][] = [['output', 'output'], ['problems', 'problems'], ['monitor', 'monitor'], ['plotter', 'plotter']];
const ALL: { id: Panel; icon: IconName; simple: boolean; view: () => ReactNode }[] = [
  ...PANELS.filter((p) => p.id !== 'memory'), { id: 'learn', icon: 'learn', simple: true, view: LearnPanel }, { id: 'examples', icon: 'bulb', simple: true, view: ExamplesPanel }, { id: 'debug', icon: 'bug', simple: false, view: DebugPanel }, { id: 'lab', icon: 'lab', simple: false, view: Lab }, ...PANELS.filter((p) => p.id === 'memory'), { id: 'pins', icon: 'pins', simple: false, view: Pins }, { id: 'git', icon: 'git', simple: false, view: GitPanel },
];

/** The flow strip: every step of board development in order, each with its live state. */
function Flow() {
  const s = useStore(), sim = useSim();
  const errors = s.diagnostics.filter((d) => /error/i.test(d.severity)).length;
  const step = (id: string, icon: IconName, title: string, sub: string, state: string, act: () => void, off = false, hint = '') => (
    <button key={id} className={`step ${state}`} disabled={off} title={hint} onClick={act}><i><Icon name={icon} size={16} /></i><span><b>{title}</b><small>{sub}</small></span></button>);
  const live = s.serial.open || sim.state !== 'off';
  return (
    <div className="flow">
      {step('board', 'boards', s.python ? 'MicroPython' : s.details?.name ?? t('selectBoard'), s.port || t('noPort'), (s.python ? s.port : s.details) ? 'ok' : 'next', () => useStore.setState({ picker: true }))}
      {s.python ? step('build', s.pyRunning ? 'stop' : 'play', t('pyRun'), s.pyRunning ? t('pyRuns') : errors ? `${errors} ${t('errors')}` : keysOf('build'), s.pyRunning ? 'busy' : errors ? 'bad' : 'next', () => void build(), !!s.busy, `${t('pyRunHelp')} (${keysOf('build')})`) : step('build', 'hammer', t('build'), s.busy === 'build' ? t('building') : errors ? `${errors} ${t('errors')}` : s.result ? `${(s.result.ms / 1000).toFixed(1)} s` : keysOf('build'), s.busy === 'build' ? 'busy' : errors ? 'bad' : s.result ? 'ok' : 'next', () => (s.busy === 'build' ? void call('build.cancel') : void build()), !s.sketch || s.busy === 'upload', keysOf('build'))}
      {step('upload', 'chipin', t(s.python ? 'pyWrite' : 'upload'), s.busy === 'upload' ? t('working') : keysOf('upload'), s.busy === 'upload' ? 'busy' : 'next', () => void upload(), !s.sketch || !!s.busy, s.python ? `${t('pyWriteHelp')} (${keysOf('upload')})` : keysOf('upload'))}
      {step('watch', 'wave', t('watch'), sim.state !== 'off' ? t('simulator') : s.serial.open ? s.serial.path : t('closed'), live ? 'live' : 'next', () => useStore.setState({ bottom: s.bottom === 'monitor' ? 'plotter' : 'monitor' }))}
    </div>
  );
}

/** The monitor or plotter in its own window, for a second screen. */
function Detached({ first }: { first: 'monitor' | 'plotter' }) {
  const s = useStore(), [view, setView] = useState(first);
  useEffect(() => { void start(); return window.ide.on('window.view', setView); }, []);
  if (!s.settings) return null;
  return <div className="app alone"><div className="btabs">{(['monitor', 'plotter'] as const).map((v) => <button key={v} className={view === v ? 'on' : ''} onClick={() => setView(v)}>{t(v)}</button>)}</div>{view === 'monitor' ? <Monitor /> : <Plotter />}<div className="toasts" role="status">{s.toasts.map((x) => <div key={x.id} className={x.bad ? 'toast bad' : 'toast'}>{x.text}</div>)}</div></div>;
}

/** Asks for what a network board needs, such as its password. The answer is not stored. */
function AskDialog() {
  const ask = useStore((s) => s.ask)!, [v, setV] = useState<Record<string, string>>({});
  return <div className="veil"><form className="picker ask pad col" role="dialog" aria-label={ask.title} onSubmit={(e) => { e.preventDefault(); ask.done(v); }} onKeyDown={(e) => { if (e.key === 'Escape') ask.done(); }}>
    <b className="wrap">{ask.title}</b>{ask.fields.map((f, i) => <label key={f.name} className="col"><span className="dim">{f.label}</span><input autoFocus={!i} type={f.secret ? 'password' : 'text'} value={v[f.name] ?? ''} onChange={(e) => setV({ ...v, [f.name]: e.target.value })} /></label>)}
    <div className="rowx"><button className={ask.bad ? 'btn main bad' : 'btn main'} type="submit">{ask.yes}</button><button className="btn" type="button" autoFocus={!ask.fields.length} onClick={() => ask.done()}>{t('dismiss')}</button></div></form></div>;
}

function App() {
  const s = useStore(), sim = useSim((x) => x.state), problems = useProblems(), intel = useIntel();
  const [offline, setOffline] = useState(!navigator.onLine); useEffect(() => { const f = () => setOffline(!navigator.onLine); window.addEventListener('online', f); window.addEventListener('offline', f); return () => { window.removeEventListener('online', f); window.removeEventListener('offline', f); }; }, []);
  const [side, setSide] = useState(290), [low, setLow] = useState(260), [card, setCard] = useState(true), [wide, setWide] = useState(window.innerWidth > 1150);
  useEffect(() => { void start(); const f = () => setWide(window.innerWidth > 1150); window.addEventListener('resize', f); return () => window.removeEventListener('resize', f); }, []);
  useEffect(listen, []);
  if (!s.settings) return null;
  const simple = s.settings.simpleMode, panels = ALL.filter((p) => p.simple || !simple);
  const current = [...panels, SETTINGS].find((p) => p.id === s.panel), View = current?.view;
  const errors = problems.filter((d) => /error/i.test(d.severity)).length, work = Object.values(s.progress)[0];
  const toggle = (id: Panel) => useStore.setState({ panel: s.panel === id ? null : id });
  const rail = (p: { id: Panel; icon: IconName }) => <button key={p.id} title={t(p.id)} aria-label={t(p.id)} className={s.panel === p.id ? 'on' : ''} onClick={() => toggle(p.id)}><Icon name={p.icon} size={23} /></button>;
  return (
    <div className="app">
      <header>
        <button className="project" title={s.sketch} onClick={openDialog}><Icon name="folder" size={17} /><b>{s.sketch?.split(/[\\/]/).pop() ?? t('openFolder')}</b></button>
        <Flow />
        <span className="grow" />
        {!simple && <button className="btn" disabled={!s.sketch || !!s.busy} onClick={() => (sim === 'off' ? guard(() => startSim()) : stopSim())}><Icon name={sim === 'off' ? 'play' : 'stop'} size={15} />{sim === 'off' ? t('simulate') : t('simStop')}</button>}
        <button className={card ? 'ib on' : 'ib'} title={t('boardCard')} aria-label={t('boardCard')} onClick={() => setCard(!card)}><Icon name="boards" size={19} /></button>
      </header>
      <main>
        <nav>{panels.map(rail)}<span className="grow" /><button title={`${t('guide')} (F1)`} aria-label={t('guide')} onClick={() => guard(() => call('app.guide'))}><Icon name="help" size={23} /></button>{rail(SETTINGS)}</nav>
        {View && <><aside style={{ width: side }}><View /></aside><div className="split v" onPointerDown={(e) => { const w = side; drag(e, (dx) => setSide(Math.min(700, Math.max(210, w + dx)))); }} /></>}
        <section>
          <div className="top pane">
            <EditorArea />
            {!s.active && !s.lesson && <div className="welcome"><p className="lead">{t('welcome')}</p><div className="rowx"><button className="btn main" onClick={openDialog}>{t('openFolder')}</button><button className="btn" onClick={newSketch}>{t('newSketch')}</button><button className="btn" onClick={newPython}>{t('newPython')}</button><button className="btn" onClick={() => useStore.setState({ panel: 'learn' })}>{t('learn')}</button><button className="btn" onClick={() => guard(() => call('app.guide'))}>{t('guide')}</button></div>
              <StartExamples />
              {s.settings.recent.length > 0 && <><h3>{t('recent')}</h3>{s.settings.recent.slice(0, 8).map((r) => <button key={r} className="recent" onClick={() => openSketch(r)}><b>{r.split(/[\\/]/).pop()}</b><span className="dim">{r}</span></button>)}</>}</div>}
          </div>
          {s.bottom && !s.lesson ? <><div className="split h" onPointerDown={(e) => { const h = low; drag(e, (_x, dy) => setLow(Math.min(window.innerHeight - 220, Math.max(120, h - dy)))); }} />
            <div className="bottom pane" style={{ height: low }}>
              <div className="btabs">{TABS.map(([id, k]) => <button key={id} className={s.bottom === id ? 'on' : ''} onClick={() => useStore.setState({ bottom: id })}>{t(k)}{id === 'problems' && problems.length > 0 && <em className={errors ? 'bad' : ''}>{problems.length}</em>}</button>)}<span className="grow" />{s.bottom === 'output' && <CopyOutput />}{(s.bottom === 'monitor' || s.bottom === 'plotter') && sim === 'off' && <button title={t('detach')} aria-label={t('detach')} onClick={() => guard(() => call('window.detach', s.bottom as 'monitor' | 'plotter'))}><Icon name="detach" size={14} /></button>}<button aria-label={t('close')} onClick={() => useStore.setState({ bottom: null })}><Icon name="close" size={14} /></button></div>
              {s.bottom === 'output' ? <Output /> : s.bottom === 'problems' ? <Problems /> : s.bottom === 'monitor' ? <Monitor /> : <Plotter />}
            </div></> : null}
        </section>
        {card && wide && !simple && <div className="dock pane"><BoardCard /></div>}
      </main>
      <footer>
        <span className={s.engine.status === 'ready' ? 'dot ok' : 'dot bad'}>{t('engine')} {t(s.engine.status)}</span>
        {work && <span className="work"><i style={{ width: `${work.percent}%` }} /><b>{work.text || t('working')}</b></span>}
        {offline && <span className="dot bad" title={t('offlineHelp')}>{t('offline')}</span>}{s.update && <span className="upd"><button className="link" onClick={() => useStore.setState({ panel: 'settings' })}>{t('newVersion')} {s.update}</button><button className="ib" title={t('skipVersion')} aria-label={t('skipVersion')} onClick={() => { void saveSettings({ skipVersion: s.update! }); useStore.setState({ update: undefined }); }}><Icon name="close" size={11} /></button></span>}
        <span className="grow" />
        {s.useProfile && s.info?.defaultProfile && <span title={t('versions')}><Icon name="pin" size={12} /> {s.info.defaultProfile}</span>}
        {s.sketch && intel.status !== 'off' && <span title={intel.message} className={intel.status === 'ready' ? 'dot ok' : intel.status === 'loading' ? 'dot' : 'dot bad'}>{t('codeCheck')} {t(intel.status === 'ready' ? 'ready' : intel.status === 'loading' ? 'starting' : intel.status === 'missing' ? 'notFound' : 'stopped')}</span>}
        {s.active && <span>{t('line')} {s.cursor.line}, {t('col')} {s.cursor.column}</span>}
        {(!s.bottom || s.lesson) && <button onClick={() => useStore.setState({ bottom: s.bottom ?? 'output', lesson: undefined })}>{t('output')}</button>}
      </footer>
      {s.picker && <BoardPicker />}
      {s.pyInstall && <PythonInstall />}{s.pyPackage && <PythonPackages />}
      {s.ask && <AskDialog key={s.ask.title} />}
      <div className="toasts" role="status">{s.toasts.map((x) => <div key={x.id} className={x.bad ? 'toast bad' : 'toast'}>{x.text}</div>)}</div>
    </div>
  );
}
const view = new URLSearchParams(location.search).get('view');
createRoot(document.getElementById('root')!).render(view === 'monitor' || view === 'plotter' ? <Detached first={view} /> : <App />);
