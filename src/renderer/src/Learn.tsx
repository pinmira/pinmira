import * as monaco from 'monaco-editor';
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { pinNumber, type PinView } from '../../shared/chip';
import { pyHint, traceback } from '../../shared/python';
import { TRACKS, type Block, type Lesson } from '../../shared/lessons';
import { boardOf, keyOf, type Entry } from '../../shared/reference';
import { reference } from './reference';
import { explain } from '../../shared/explain';
import { fold } from '../../shared/examples';
import { errorText, t, type Key } from './i18n';
import { Icon } from './icons';
import type { FromSim, ToSim } from './sim.worker';
import SimWorker from './sim.worker?worker';
import { call, guard, openExample, saveSettings, useStore } from './store';

/** Loaded once per language; panel and page share the list. */
let loaded: { language?: string; list: Promise<Lesson[]> } | undefined;
const useLessons = () => { const [list, setList] = useState<Lesson[]>([]), language = useStore((s) => s.settings?.language); useEffect(() => { if (!loaded || loaded.language !== language) loaded = { language, list: call('learn.list') }; const mine = loaded; void guard(async () => { try { setList(await mine.list); } catch (e) { if (loaded === mine) loaded = undefined; throw e; } }); }, [language]); return list; };
const open = (id?: string) => useStore.setState({ lesson: id, diff: undefined });
const none: string[] = [];
const useReference = () => { const [list, setList] = useState<Entry[]>([]), language = useStore((s) => s.settings?.language); useEffect(() => { void reference().then(setList); }, [language]); return list; };

export function LearnPanel() {
  const list = useLessons(), now = useStore((s) => s.lesson), done = useStore((s) => s.settings?.learned) ?? none, next = list.find((x) => !done.includes(x.id)), count = list.filter((x) => done.includes(x.id)).length, refs = useReference(), [q, setQ] = useState(''), f = fold(q.trim());
  const row = (x: Lesson) => <button key={x.id} className={now === x.id ? 'lesson on' : 'lesson'} onClick={() => open(x.id)}><i className={done.includes(x.id) ? 'ok' : ''}>{done.includes(x.id) && <Icon name="check" size={11} />}</i><span>{x.title}</span><small>{x.minutes} {t('min2')}</small></button>;
  const command = (e: Entry) => <button key={keyOf(e)} className={now === 'ref:' + keyOf(e) ? 'lesson on' : 'lesson'} title={e.about} onClick={() => open('ref:' + keyOf(e))}><span><code>{e.name}</code></span></button>, groups = [...new Set(refs.map((e) => e.group))];
  const found = f.length > 0 ? refs.filter((e) => fold(e.name).includes(f) || (f.length > 2 && fold(e.about).includes(f))).sort((a, b) => Number(fold(b.name).startsWith(f)) - Number(fold(a.name).startsWith(f)) || a.name.length - b.name.length).slice(0, 15) : [];
  const words = f.length > 1 ? list.flatMap((x) => x.words.filter(([w]) => fold(w).includes(f)).map(([w, d]) => ({ w, d, x }))).sort((a, b) => Number(fold(b.w).startsWith(f)) - Number(fold(a.w).startsWith(f))).slice(0, 12) : [], hits = f.length > 1 ? list.filter((x) => fold(x.title + ' ' + x.goal).includes(f)) : [];
  return <><div className="phead"><b>{t('learn')}</b><span className="dim">{count} / {list.length}</span></div>
    <div className="scroll">
      <div className="pad col"><div className="bar"><i style={{ width: `${list.length ? (100 * count) / list.length : 0}%` }} /></div>{next && now !== next.id && <button className="btn main" onClick={() => open(next.id)}>{t(done.length ? 'learnGoOn' : 'learnStart')}: {next.title}</button>}<input value={q} placeholder={t('learnFind')} aria-label={t('learnFind')} onChange={(e) => setQ(e.target.value)} /></div>
      {f.length > 0 ? <>{found.map((e) => <button key={keyOf(e)} className="word" onClick={() => open('ref:' + keyOf(e))}><b><code>{e.name}</code></b><span>{e.about}</span></button>)}{words.map(({ w, d, x }) => <button key={x.id + w} className="word" onClick={() => open(x.id)}><b>{w}</b><span>{d}</span></button>)}{hits.map(row)}{!words.length && !hits.length && !found.length && <p className="pad dim">{t('learnNone')}</p>}</> : <>{TRACKS.map((k) => { const l = list.filter((x) => x.track === k), d = l.filter((x) => done.includes(x.id)).length; return l.length ? <details key={k} className="sec" open={l.some((x) => x.id === now || x.id === next?.id) || undefined}><summary>{t(`track_${k}` as Key)}<em>{d}/{l.length}</em></summary>{l.map(row)}</details> : null; })}{refs.length > 0 && <details className="sec" open={now?.startsWith('ref:') || undefined}><summary>{t('refs')}<em>{refs.length}</em></summary>{groups.map((g) => <details key={g} className="sub"><summary>{g}</summary>{refs.filter((e) => e.group === g).map(command)}</details>)}</details>}</>}
    </div></>;
}

/** One command. */
function RefPage({ e }: { e: Entry }) {
  const h = (k: Key) => <h2>{t(k)}</h2>;
  return <article key={keyOf(e)}><h1><code>{e.name}</code></h1><p className="goal">{rich(e.about)}</p>
    {h('refUse')}<pre className="code2">{e.use.join('\n')}</pre>{e.params.length > 0 && <>{h('refParams')}<table><tbody>{e.params.map(([n, x]) => <tr key={n}><td><code>{n}</code></td><td>{rich(x)}</td></tr>)}</tbody></table></>}{e.gives && <>{h('refGives')}<p>{rich(e.gives)}</p></>}
    {e.code && <>{h('refExample')}{e.python && !/\bnetwork\b|\bbluetooth\b|\bespnow\b/.test(e.code) ? <Run b={{ type: 'run', code: e.code, inputs: [], python: true }} id={'ref-' + e.name} /> : e.python ? <><pre className="code2">{e.code}</pre><p className="dim">{t('pyRealBoard')}</p></> : boardOf(e.code) === 'uno' ? <Run b={{ type: 'run', code: e.code, inputs: [] }} id={'ref-' + e.name} /> : <><pre className="code2">{e.code}</pre><p className="dim">{t('refReal')} {{ esp32: 'ESP32', esp8266: 'ESP8266', leonardo: 'Leonardo' }[boardOf(e.code)]}</p></>}</>}{e.traps.map((x) => <div key={x} className="callout warn"><b>{t('refTraps')}</b> {rich(x)}</div>)}{e.boards && <>{h('refBoards')}<p>{rich(e.boards)}</p></>}
    {e.see.length > 0 && <>{h('refSee')}<div className="rowx">{e.see.map((x) => <button key={x} className="btn" onClick={() => open('ref:' + (e.python ? 'py ' : '') + x)}><code>{x}</code></button>)}</div></>}{e.lesson && <p><button className="btn main" onClick={() => open(e.lesson)}>{t('refLesson')}</button></p>}</article>;
}
/** **bold**, `code` and [text](lesson:id) inside a text. */
function rich(s: string): ReactNode[] {
  return s.split(/(\*\*[^*]+\*\*|\*[^*\s`][^*`]*\*|`[^`]+`|\[[^\]]+\]\(lesson:[\w-]+\))/).map((x, i) => {
    if (x.startsWith('**')) return <b key={i}>{rich(x.slice(2, -2))}</b>;
    if (/^\*[^*]+\*$/.test(x)) return <i key={i}>{x.slice(1, -1)}</i>;
    if (x.startsWith('`')) return <code key={i}>{x.slice(1, -1)}</code>;
    const m = /^\[(.+)\]\(lesson:(.+)\)$/.exec(x);
    return m ? <button key={i} className="link" onClick={() => open(m[2])}>{m[1]}</button> : x;
  });
}
function Quiz({ b }: { b: Extract<Block, { type: 'quiz' }> }) {
  const [pick, setPick] = useState<number>();
  return <div className="quiz"><b>{rich(b.question)}</b>{b.options.map((o, i) => <div key={i}><button className={pick === undefined ? 'opt' : pick === i ? (o.right ? 'opt right' : 'opt wrong') : 'opt'} aria-pressed={pick === i} onClick={() => setPick(i)}>{rich(o.text)}</button>{pick === i && o.why && <p className={o.right ? 'good' : 'wrn'}>{rich(o.why)}</p>}</div>)}</div>;
}
/** Code that can be changed and run on a simulated Uno, right in the lesson. */
function Run({ b, id }: { b: Extract<Block, { type: 'run' }>; id: string }) {
  const host = useRef<HTMLDivElement>(null), ed = useRef<monaco.editor.IStandaloneCodeEditor>(undefined), worker = useRef<Worker>(undefined), text = useRef('');
  const [state, setState] = useState<'off' | 'build' | 'on'>('off'), [out, setOut] = useState(''), [pins, setPins] = useState<PinView[]>([]), [error, setError] = useState(''), [notes, setNotes] = useState<string[]>([]), [volts, setVolts] = useState<Record<string, number>>({}), [levels, setLevels] = useState<Record<string, boolean>>({}), [say, setSay] = useState(''), attempt = useRef(0);
  const post = (m: ToSim) => worker.current?.postMessage(m);
  const late = useRef<ReturnType<typeof setTimeout>>(undefined);
  /** Shows output that still waits for its turn, so the last line of a program that ended is not lost. */
  const flush = () => { if (late.current === undefined) return; clearTimeout(late.current); late.current = undefined; setOut(text.current); };
  const stop = () => { attempt.current++; worker.current?.terminate(); worker.current = undefined; flush(); setState('off'); };
  useEffect(() => {
    const e = ed.current = monaco.editor.create(host.current!, { value: b.code, language: b.python ? 'python' : 'cpp', automaticLayout: true, minimap: { enabled: false }, scrollBeyondLastLine: false, fontSize: 14, fontFamily: 'Cascadia Code, Consolas, monospace', tabSize: b.python ? 4 : 2, padding: { top: 8, bottom: 8 }, lineNumbersMinChars: 3, scrollbar: { alwaysConsumeMouseWheel: false } });
    const fit = () => { if (host.current) host.current.style.height = Math.min(620, e.getContentHeight()) + 'px'; }; fit(); const s = e.onDidContentSizeChange(fit);
    return () => { stop(); s.dispose(); e.getModel()?.dispose(); e.dispose(); };
  }, [b]);
  const mark = (line: number, message: string) => ({ message, severity: monaco.MarkerSeverity.Error, startLineNumber: line, startColumn: 1, endLineNumber: line, endColumn: 1000 });
  /** A new simulator whose messages go to this box. */
  const listen = () => {
    const w = worker.current = new SimWorker(), decoder = new TextDecoder(); let shown = 0;
    w.onmessage = (e: MessageEvent<FromSim>) => {
      const m = e.data;
      if (m.type === 'state') setPins(m.pins); else if (m.type === 'error') { setError(m.message); stop(); }
      else if (m.type === 'ended') { const p = m.error.trim() ? traceback(m.error, (f) => f === 'main.py') : undefined; if (p) { if (p.line) monaco.editor.setModelMarkers(ed.current!.getModel()!, 'lesson', [mark(p.line, p.message)]); setError(`${p.line ? `${t('line')} ${p.line}: ` : ''}${p.message}${pyHint(p.message) ? ` · ${pyHint(p.message)}` : ''}`); } stop(); }
      else if (m.type === 'serial') { text.current = (text.current + decoder.decode(m.data, { stream: true })).slice(-6000); const now = performance.now(); if (now - shown > 60) { shown = now; setOut(text.current); } else late.current ??= setTimeout(flush, 80); }
    };
  };
  const high = b.python ? 3.3 : 5, half = high / 2;
  /** Buttons and sliders as they stand on the page. */
  const outside = () => { for (const n of b.inputs) if (n.startsWith('A')) post({ type: 'analog', channel: Number(n.slice(1)), volts: volts[n] ?? half }); else post({ type: 'pin', pin: pinNumber(n), level: true }); };
  const start = async () => {
    stop(); const mine = ++attempt.current; setState('build'); setOut(''); setError(''); setNotes([]); setPins([]); text.current = '';
    try {
      const code = ed.current!.getValue();
      if (b.python) {
        const p = await call('py.check', 'main.py', code); if (mine !== attempt.current) return;
        monaco.editor.setModelMarkers(ed.current!.getModel()!, 'lesson', p ? [mark(p.line, p.message)] : []);
        if (p) { setState('off'); setError(`${t('line')} ${p.line}: ${pyHint(p.message) ?? p.message}`); return; }
        const [program, rom] = await Promise.all([call('py.program'), call('sim.rom')]); if (mine !== attempt.current) return;
        listen(); post({ type: 'speed', value: 1 }); post({ type: 'python', program, rom, files: [{ path: 'main.py', data: new TextEncoder().encode(code) }] }); outside(); setState('on'); return;
      }
      const r = await call('learn.build', code);
      if (mine !== attempt.current) return;
      monaco.editor.setModelMarkers(ed.current!.getModel()!, 'lesson', r.errors.map((x) => ({ message: x.message, severity: monaco.MarkerSeverity.Error, startLineNumber: x.line, startColumn: x.column, endLineNumber: x.line, endColumn: x.column + 1 })));
      setNotes(r.warnings.map((x) => `${t('line')} ${x.line}: ${explain(x.message)?.text ?? x.message.split('\n')[0]}`).filter((x, i, l) => l.indexOf(x) === i).slice(0, 4));
      if (!r.hex) { setState('off'); setError(r.errors[0] ? `${t('line')} ${r.errors[0].line}: ${explain(r.errors[0].message)?.text ?? r.errors[0].message.split('\n')[0]}` : r.error ?? ''); return; }
      listen();
      post({ type: 'speed', value: 1 }); post({ type: 'start', chip: { kind: 'avr', mcu: 'atmega328p', hz: 16e6, variant: 'standard' }, program: r.hex, points: [] });
      outside();
      setState('on');
    } catch (e) { if (mine === attempt.current) { setState('off'); setError(errorText(e)); } }
  };
  const press = (n: string, down: boolean) => { setLevels((l) => ({ ...l, [n]: down })); post({ type: 'pin', pin: pinNumber(n), level: !down }); };
  const outs = pins.filter((p) => p.mode === 'out'), missing = /platform.*not installed|not found.*avr|Unknown FQBN/i.test(error);
  return <div className="runbox"><div ref={host} className="runcode" />
    <div className="runbar">{state === 'off' ? <button className="btn main" onClick={start}><Icon name="play" size={14} />{t('run')}</button> : <button className="btn" onClick={stop}><Icon name="stop" size={14} />{state === 'build' ? t('building') : t('stop')}</button>}
      <button className="btn" onClick={() => { ed.current?.setValue(b.code); setError(''); setNotes([]); const m = ed.current?.getModel(); if (m) monaco.editor.setModelMarkers(m, 'lesson', []); }}>{t('lessonReset')}</button><button className="btn" onClick={() => guard(async () => { const d = await call('learn.project', id, ed.current!.getValue(), b.python); open(); await openExample('project:' + d); })}>{t('lessonOpen')}</button>
      {b.inputs.map((n) => (n.startsWith('A') ? <label key={n}>{n}<input type="range" min={0} max={high} step={0.05} value={volts[n] ?? half} onChange={(e) => { const v = Number(e.target.value); setVolts((x) => ({ ...x, [n]: v })); post({ type: 'analog', channel: Number(n.slice(1)), volts: v }); }} /><span className="num2">{(volts[n] ?? half).toFixed(2)} V</span></label> : <button key={n} className={levels[n] ? 'btn hold on' : 'btn hold'} disabled={state !== 'on'} onPointerDown={() => press(n, true)} onPointerUp={() => press(n, false)} onPointerLeave={() => levels[n] && press(n, false)}>{t('lessonPress')} {n}</button>))}
      {outs.map((p) => <span key={p.name} className="lamp"><i style={{ opacity: 0.12 + 0.88 * p.duty }} />{p.name}</span>)}</div>
    {notes.length > 0 && <div className="wrn pad"><b>{t('lessonNotes')}</b>{notes.map((x) => <div key={x}>{x}</div>)}</div>}
    {error && <p className="err pad">{missing ? <>{t('lessonNeedsAvr')} <button className="btn small" onClick={() => guard(async () => { setError(t('working')); await call('platforms.install', 'arduino:avr', ''); setError(''); })}>{t('install')}</button></> : error}</p>}
    {(out || state === 'on') && <><pre className="runout" aria-live="off">{out || '…'}</pre>{/Serial\.(read|available)|\binput\(|stdin/.test(b.code) ? <form className="rowx runsay" onSubmit={(e) => { e.preventDefault(); post({ type: 'serial', data: new TextEncoder().encode(say + (b.python ? '\r' : '\n')) }); setSay(''); }}><input value={say} placeholder={t('sendHint')} disabled={state !== 'on'} onChange={(e) => setSay(e.target.value)} /><button className="btn" disabled={state !== 'on'}>{t('send')}</button></form> : null}</>}
  </div>;
}
/** The second floor of a lesson: closed for beginners, open for those who want it. */
function Deep({ b, id }: { b: Extract<Block, { type: 'deep' }>; id: string }) {
  const always = useStore((s) => s.settings?.lessonDeep), [shown, setShown] = useState<boolean>();
  const on = shown ?? !!always;
  return <section className={on ? 'deep on' : 'deep'}><button className="deephead" aria-expanded={on} onClick={() => setShown(!on)}><Icon name={on ? 'down' : 'right'} size={13} />{t('lessonDeep')}: {b.title}</button>{on && <div>{b.blocks.map((x, i) => <Part key={i} b={x} id={id} />)}</div>}</section>;
}
function Part({ b, id }: { b: Block; id: string }) {
  switch (b.type) {
    case 'h': return <h2>{rich(b.text)}</h2>;
    case 'p': return <p>{rich(b.text)}</p>;
    case 'list': { const L = b.ordered ? 'ol' : 'ul'; return <L>{b.items.map((x, i) => <li key={i}>{rich(x)}</li>)}</L>; }
    case 'code': return <pre className="code2">{b.text}</pre>;
    case 'svg': return <div className="figure" dangerouslySetInnerHTML={{ __html: b.text }} />; // Comes with the app, never from a project.
    case 'table': return <table><thead><tr>{b.rows[0].map((x, i) => <th key={i}>{rich(x)}</th>)}</tr></thead><tbody>{b.rows.slice(1).map((r, i) => <tr key={i}>{r.map((x, j) => <td key={j}>{rich(x)}</td>)}</tr>)}</tbody></table>;
    case 'note': case 'warn': case 'task': return <div className={`callout ${b.type}`}><b>{t(`lesson_${b.type}` as Key)}</b> {rich(b.text)}</div>;
    case 'run': return <Run b={b} id={id} />;
    case 'math': return <pre className="math">{b.text}</pre>;
    case 'deep': return <Deep b={b} id={id} />;
    case 'sources': return <details className="sources"><summary>{t('lessonSources')} ({b.items.length})</summary><ol>{b.items.map((x) => <li key={x.url}>{rich(x.text)} <button className="link" onClick={() => call('shell.open', x.url)}>{new URL(x.url).hostname}</button></li>)}</ol></details>;
    case 'quiz': return <Quiz b={b} />;
  }
}
/** The open lesson, in place of the editor. */
export function LessonView() {
  const list = useLessons(), id = useStore((s) => s.lesson), done = useStore((s) => s.settings?.learned) ?? none, deep = useStore((s) => s.settings?.lessonDeep), page = useRef<HTMLDivElement>(null), at = list.findIndex((x) => x.id === id), l = list[at], after = list[at + 1];
  useEffect(() => { page.current?.scrollTo(0, 0); }, [id]);
  const refs = useReference(), entry = id?.startsWith('ref:') ? refs.find((e) => 'ref:' + keyOf(e) === id) : undefined;
  if (entry) return <div className="editor lessonview"><div className="tabs"><span className="tab on">{t('refs')} · {entry.group}</span><span className="grow" /><button className="ib" title={t('close')} aria-label={t('close')} onClick={() => open()}><Icon name="close" size={14} /></button></div><div className="lessonpage" ref={page}><RefPage e={entry} /></div></div>;
  if (!l) return null;
  const finish = async () => { if (!done.includes(l.id)) await saveSettings({ learned: [...done, l.id] }); open(after?.id); };
  return <div className="editor lessonview"><div className="tabs"><span className="tab on">{t('learn')} · {t(`track_${l.track}` as Key)}</span><span className="grow" /><label className="dim"><input type="checkbox" checked={!!deep} onChange={(e) => saveSettings({ lessonDeep: e.target.checked })} />{t('lessonAlwaysDeep')}</label><button className="ib" title={t('close')} aria-label={t('close')} onClick={() => open()}><Icon name="close" size={14} /></button></div>
    <div className="lessonpage" ref={page}><article key={l.id}><h1>{l.title}</h1><p className="goal">{l.goal}</p>{l.words.length > 0 && <dl className="words">{l.words.map(([w, x]) => <div key={w}><dt>{w}</dt><dd>{x}</dd></div>)}</dl>}
      {l.blocks.map((b, i) => <Part key={i} b={b} id={l.id} />)}
      <div className="lessonend">{at > 0 && <button className="btn" onClick={() => open(list[at - 1].id)}>← {list[at - 1].title}</button>}<span className="grow" /><button className="btn main" onClick={finish}>{after ? `${t('lessonNext')}: ${after.title} →` : t('lessonDone')}</button></div></article></div></div>;
}
