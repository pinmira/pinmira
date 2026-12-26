import { useEffect, useState } from 'react';
import { t } from './i18n';
import { call, guard, refreshSketch, saveAll, saveSettings, toast, useStore } from './store';

type Item = { path: string; change: 'send' | 'receive' | 'removeThere' | 'removeHere' | 'conflict' };
const SIGN = { send: '↑', receive: '↓', removeThere: '✕↑', removeHere: '✕↓', conflict: '!' } as const;
/** Keeps the project the same as its copy in a cloud folder, on a network drive or a USB stick. */
export function SyncSection() {
  const { sketch, settings, tree } = useStore(), dir = settings?.syncDir, [list, setList] = useState<Item[]>(), [error, setError] = useState(false), [busy, setBusy] = useState(false), [choice, setChoice] = useState<Record<string, 'mine' | 'theirs'>>({});
  const look = async () => { if (!sketch || !dir) { setList(undefined); return; } try { setList(await call('sync.preview', sketch)); setError(false); } catch { setList(undefined); setError(true); } };
  useEffect(() => { void look(); }, [sketch, dir, tree]);
  const choose = () => guard(async () => { if (await call('sync.choose')) await saveSettings({}); });
  const run = async () => { setBusy(true); await guard(async () => { if (!(await saveAll())) return; const r = await call('sync.run', sketch!, choice); setChoice({}); await refreshSketch(); toast(`${t('syncDone')}: ${r.done}${r.left.length ? ` · ${t('syncLeft')}: ${r.left.length}` : ''}`); }); setBusy(false); await look(); };
  return <details className="sec"><summary>{t('sync')}{!!list?.length && <em>{list.length}</em>}</summary><div className="pad col">
    <p className="dim">{t('syncHelp')}</p>
    <div className="rowx"><button className="btn" onClick={choose}>{t(dir ? 'syncOther' : 'syncChoose')}</button></div>
    {dir && <span className="dim wrap">{dir}</span>}{error && <p className="err">{t('syncGone')}</p>}
    {list && (list.length ? <>{list.slice(0, 200).map((x) => <div key={x.path} className="syncrow"><b className={x.change === 'conflict' ? 'err' : ''}>{SIGN[x.change]}</b><span title={x.path}>{x.path}</span>{x.change === 'conflict' && <select aria-label={x.path} value={choice[x.path] ?? ''} onChange={(e) => setChoice({ ...choice, [x.path]: e.target.value as 'mine' })}><option value="">{t('syncAsk')}</option><option value="mine">{t('syncMine')}</option><option value="theirs">{t('syncTheirs')}</option></select>}</div>)}
      <button className="btn main" disabled={busy} onClick={run}>{t('syncRun')}</button></> : <span className="good">{t('syncSame')}</span>)}
  </div></details>;
}
