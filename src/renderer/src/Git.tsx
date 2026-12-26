import { useEffect, useState } from 'react';
import type { GitFile, GitState } from '../../shared/api';
import { errorText, t } from './i18n';
import { Icon } from './icons';
import { SyncSection } from './Sync';
import { call, guard, openFile, refreshSketch, samePath, saveAll, sure, toast, useStore } from './store';

const LETTER = { new: '+', changed: '•', deleted: '−', renamed: '→', conflict: '!' } as const;
/** What changed since the last commit, for the open project. */
export function GitPanel() {
  const { sketch, tree, diff } = useStore(), [s, setS] = useState<GitState>(), [error, setError] = useState(''), [off, setOff] = useState<Set<string>>(new Set()), [text, setText] = useState(''), [busy, setBusy] = useState(false);
  const load = async (ask = false) => { if (!sketch) return; try { setS(await call('git.state', sketch, ask)); setError(''); } catch (e) { setS(undefined); setError(errorText(e)); } };
  useEffect(() => { void load(); }, [sketch, tree]);
  const run = async (f: () => Promise<unknown>) => { setBusy(true); const ok = await guard(async () => { await f(); return true; }); setBusy(false); await load(); return ok; };
  const full = (f: string) => { const sep = sketch!.includes('\\') ? '\\' : '/'; return s!.root + sep + f.replace(/\//g, sep); };
  const chosen = s?.files.filter((f) => !off.has(f.path)) ?? [];
  const commit = async () => {
    const files = chosen.flatMap((f) => (f.from ? [f.path, f.from] : [f.path])), go = async () => { await saveAll(); await call('git.commit', sketch!, files, text); setText(''); toast(t('gitDone')); };
    setBusy(true);
    try { await go(); } catch (e) {
      if (!/GIT_IDENTITY/.test(String(e))) toast(errorText(e), true);
      else {
        const v = await new Promise<Record<string, string> | undefined>((ok) => useStore.setState({ ask: { title: t('gitWho'), yes: t('saveIt'), fields: [{ name: 'name', label: t('gitName'), secret: false }, { name: 'email', label: t('gitEmail'), secret: false }], done: (x) => { useStore.setState({ ask: undefined }); ok(x); } } }));
        if (v?.name?.trim() && v.email?.trim()) await guard(async () => { await call('git.identity', sketch!, v.name.trim(), v.email.trim()); await go(); });
      }
    }
    setBusy(false); await load();
  };
  const show = async (f: GitFile) => { if (f.state === 'deleted') { useStore.setState({ diff: { path: full(f.path), name: f.path, old: await call('git.old', sketch!, f.path), gone: true } }); return; } await openFile(full(f.path)); const path = useStore.getState().active; if (path && samePath(path, full(f.path))) useStore.setState({ diff: { path, name: f.path, old: f.state === 'new' ? '' : await call('git.old', sketch!, f.from ?? f.path) } }); };
  const discard = async (f: GitFile) => { if (await sure(`${f.path}: ${t('gitDiscardAsk')}`, t('gitDiscard'))) { useStore.setState({ diff: undefined }); await run(async () => { await call('git.discard', sketch!, f); await refreshSketch(); }); } };
  return (
    <>
      <div className="phead"><b>{t('git')}</b><span>{s?.branch && <em className="dim">{s.branch}{s.ahead > 0 && ` ↑${s.ahead}`}{s.behind > 0 && ` ↓${s.behind}`}</em>}<button className="ib" title={t('refresh')} aria-label={t('refresh')} onClick={() => void load(true)}><Icon name="refresh" size={16} /></button></span></div>
      <div className="scroll">
        {!sketch ? <p className="pad dim">{t('welcome')}</p> : error ? <p className="pad dim">{error}</p> : !s ? <p className="pad dim">{t('working')}</p> : !s.root ? <div className="pad col"><p className="dim">{t('gitNone')}</p><button className="btn main" disabled={busy} onClick={() => run(() => call('git.init', sketch))}>{t('gitInit')}</button></div> : <>
          <div className="pad col">
            <textarea rows={2} value={text} placeholder={t('gitMessage')} aria-label={t('gitMessage')} onChange={(e) => setText(e.target.value)} onKeyDown={(e) => { if (e.ctrlKey && e.key === 'Enter' && text.trim() && chosen.length) void commit(); }} />
            <button className="btn main" disabled={busy || !text.trim() || !chosen.length} onClick={commit}>{t('gitCommit')} ({chosen.length})</button>
            {s.remote && <div className="rowx"><button className="btn" disabled={busy} onClick={() => run(() => call('git.sync', sketch, 'pull'))}>{t('gitPull')}</button><button className="btn" disabled={busy} onClick={() => run(() => call('git.sync', sketch, 'push'))}>{t('gitPush')}</button></div>}
          </div>
          <div className="group">{t('gitChanges')}</div>
          {!s.files.length && <p className="pad dim">{t('gitClean')}</p>}
          {s.files.map((f) => <div key={f.path} className={diff?.name === f.path ? 'gitrow on' : 'gitrow'}>
            <input type="checkbox" checked={!off.has(f.path)} aria-label={f.path} onChange={() => setOff((o) => { const n = new Set(o); if (!n.delete(f.path)) n.add(f.path); return n; })} />
            <button className="grow" title={f.path} onClick={() => guard(() => show(f))}><b className={`g-${f.state}`}>{LETTER[f.state]}</b><span>{f.path}</span></button>
            <button className="ib" title={t('gitDiscard')} aria-label={`${t('gitDiscard')} ${f.path}`} onClick={() => discard(f)}><Icon name="undo" size={14} /></button></div>)}
          {s.log.length > 0 && <><div className="group">{t('gitLog')}</div>{s.log.map((c) => <div key={c.hash} className="commit" title={`${c.hash} · ${c.author}`}><span>{c.text}</span><small className="dim">{new Date(c.time).toLocaleDateString()} · {c.author}</small></div>)}</>}
        </>}
        {sketch && <SyncSection />}
      </div>
    </>
  );
}
