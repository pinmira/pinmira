import { useEffect, useMemo, useState } from 'react';
import type { Firmware } from '../../shared/api';
import type { BoardFile } from '../../shared/python';
import { t } from './i18n';
import { Icon } from './icons';
import { installPython } from './python';
import { call, guard, openFile, refreshSketch, sure, toast, useStore } from './store';

const size = (n: number) => (n < 1024 ? `${n} B` : n < 1048576 ? `${(n / 1024).toFixed(1)} KB` : `${(n / 1048576).toFixed(1)} MB`);

/** What is stored on the board, below the files of the project. */
export function PythonFiles() {
  const { port, sketch, busy, pyRunning, pyStamp } = useStore(), [open, setOpen] = useState(false), [list, setList] = useState<{ files: BoardFile[]; free: number; space: number; machine: string; release: string }>(), [work, setWork] = useState(false);
  const act = async (f: () => Promise<unknown>) => { setWork(true); await guard(f); setWork(false); }, load = () => act(async () => setList(await call('py.files', port)));
  useEffect(() => { setList(undefined); }, [port, sketch, pyStamp]);
  const off = !port || !!busy || work || pyRunning;
  const take = (f: BoardFile) => act(async () => {
    const mine = sketch + (sketch!.includes('\\') ? '\\' : '/') + f.path; if (await call('fs.read', mine).then(() => true, () => false) && !(await sure(`${f.path}: ${t('pyTakeAsk')}`, t('pyTake')))) return;
    const to = await call('py.get', port, f.path, sketch!); await refreshSketch(); if (/\.(py|txt|json|csv|html|md)$/i.test(to)) await openFile(to); toast(`${t('saved')}: ${f.path}`);
  });
  const drop = (f: BoardFile) => act(async () => { if (!(await sure(`${f.path}: ${t('pyDelAsk')}`, t('pyDel')))) return; await call('py.remove', port, f.path); setList(await call('py.files', port)); });
  return <div className="pyfiles"><button className="group excat" aria-expanded={open} onClick={() => setOpen(!open)}><Icon name={open ? 'down' : 'right'} size={12} />{t('pyBoard')}</button>
    {open && <div className="pad col"><p className="dim">{t('pyBoardHelp')}</p><div className="rowx"><button className="btn" disabled={off} onClick={load}>{work ? t('working') : t('pyShow')}</button><button className="btn" disabled={!!busy || pyRunning} onClick={() => useStore.setState({ pyInstall: true })}>{t('pyInstall')}</button><button className="btn" disabled={!!busy} onClick={() => useStore.setState({ pyPackage: true })}>{t('pyPackages')}</button><button className="btn" disabled={off} title={t('pyClockHelp')} onClick={() => act(async () => toast(`${t('pyClockDone')}: ${await call('py.clock', port)}`))}>{t('pyClock')}</button></div>
      {list && <><p className="dim">{list.machine} · MicroPython {list.release}{list.space > 0 && ` · ${t('pyFree')}: ${size(list.free)} / ${size(list.space)}`}</p>{!list.files.length && <p className="dim">{t('pyEmpty')}</p>}
        <div className="pylist">{list.files.map((f) => <div key={f.path} className="rowx"><span className="grow" title={f.path}>{f.path}</span><em className="dim">{size(f.size)}</em><button className="ib" disabled={off} title={t('pyTake')} aria-label={`${t('pyTake')}: ${f.path}`} onClick={() => take(f)}><Icon name="take" size={14} /></button><button className="ib" disabled={off} title={t('pyDel')} aria-label={`${t('pyDel')}: ${f.path}`} onClick={() => drop(f)}><Icon name="close" size={13} /></button></div>)}</div></>}
    </div>}</div>;
}

/** Packages of the official index, added to the project. */
export function PythonPackages() {
  const { sketch } = useStore(), [all, setAll] = useState<{ name: string; version: string; description: string }[]>(), [q, setQ] = useState(''), [work, setWork] = useState(''), close = () => useStore.setState({ pyPackage: false });
  useEffect(() => { void guard(async () => setAll(await call('py.packages'))).then((ok) => { void ok; setAll((x) => x ?? []); }); }, []);
  useEffect(() => { const f = (e: KeyboardEvent) => { if (e.key === 'Escape' && !useStore.getState().ask) close(); }; window.addEventListener('keydown', f, true); return () => window.removeEventListener('keydown', f, true); }, []);
  const list = useMemo(() => { const w = q.toLowerCase().split(/\s+/).filter(Boolean); return all?.filter((p) => w.every((x) => `${p.name} ${p.description}`.toLowerCase().includes(x))) ?? []; }, [all, q]);
  const add = async (name: string) => {
    if (!sketch) return; const lib = useStore.getState().tree.find((f) => f.dir && f.name === 'lib')?.children ?? [], first = name.split('.')[0].replace(/-.*/, ''); if (lib.some((f) => f.name === first + '.py' || (f.dir && f.name === first && first === name)) && !(await sure(`${name}: ${t('pyPackageAsk')}`, t('pyPackageAdd')))) return;
    setWork(name); const r = await guard(() => call('py.addPackage', sketch, name)); setWork(''); if (!r) return; await refreshSketch(); toast(`${t('pyPackageDone')}: ${r.files.join(', ')}`); close();
  };
  return <div className="veil" onMouseDown={(e) => { if (e.target === e.currentTarget) close(); }}><div className="picker pyinstall" role="dialog" aria-label={t('pyPackages')}>
    <div className="pad col"><b>{t('pyPackages')}</b><span className="dim">{t('pyPackagesHelp')}</span></div><input autoFocus value={q} placeholder={t('pyPackageFind')} aria-label={t('pyPackageFind')} onChange={(e) => setQ(e.target.value)} />
    <div className="scroll">{list.map((p) => <div key={p.name} className="brow"><b>{p.name}</b><em>{p.version}{p.description ? ` · ${p.description}` : ''}</em><button className="btn small" disabled={!!work} onClick={() => void add(p.name)}>{work === p.name ? t('working') : t('pyPackageAdd')}</button></div>)}{!list.length && <p className="pad dim">{all ? t('noResults') : t('working')}</p>}</div>
    <div className="pad rowx"><button className="btn" onClick={close}>{t('close')}</button></div></div></div>;
}
/** Choosing the board MicroPython is put on. */
export function PythonInstall() {
  const { port, busy, progress } = useStore(), [all, setAll] = useState<Firmware[]>([]), [q, setQ] = useState(''), [id, setId] = useState('');
  const close = () => useStore.setState({ pyInstall: false });
  useEffect(() => { void guard(async () => setAll(await call('py.boards'))); }, []);
  useEffect(() => { const f = (e: KeyboardEvent) => { if (e.key === 'Escape' && !useStore.getState().ask && !useStore.getState().busy) close(); }; window.addEventListener('keydown', f, true); return () => window.removeEventListener('keydown', f, true); }, []);
  // The boards most people have come first.
  const list = useMemo(() => { const w = q.toLowerCase().split(/\s+/).filter(Boolean), top = ['RPI_PICO', 'RPI_PICO_W', 'RPI_PICO2', 'RPI_PICO2_W', 'ESP32_GENERIC', 'ESP32_GENERIC_S3', 'ESP32_GENERIC_C3', 'ESP32_GENERIC_C6', 'ESP8266_GENERIC'], rank = (b: Firmware) => { const i = top.indexOf(b.id); return i < 0 ? 99 : i; }; return all.filter((b) => w.every((x) => `${b.name} ${b.vendor} ${b.mcu} ${b.id}`.toLowerCase().includes(x))).sort((a, b) => rank(a) - rank(b)); }, [all, q]);
  const b = all.find((x) => x.id === id), go = async () => { if (!b) return; if (b.how === 'page') { await guard(() => call('shell.open', `https://micropython.org/download/${b.id}/`)); return; } if (!(await sure(`${b.vendor} ${b.name}${port ? ` · ${port}` : ''}: ${t('pyInstallAsk')}`, t('install')))) return; if (await installPython(b.id)) close(); };
  return <div className="veil" onMouseDown={(e) => { if (e.target === e.currentTarget && !busy) close(); }}><div className="picker pyinstall" role="dialog" aria-label={t('pyInstall')}>
    <div className="pad col"><b>{t('pyInstall')}</b><span className="dim">{t('pyInstallHelp')}</span></div><input autoFocus value={q} placeholder={t('pyFind')} aria-label={t('pyFind')} onChange={(e) => setQ(e.target.value)} />
    <div className="scroll">{list.map((x) => <button key={x.id} className={x.id === id ? 'brow on' : 'brow'} disabled={!!busy} onClick={() => setId(x.id)}><b>{x.name}</b><em>{x.vendor} · {x.mcu.toUpperCase()}</em></button>)}{!list.length && <p className="pad dim">{t('noResults')}</p>}</div>
    <div className="pad col">{b && <span className="dim">{t(b.how === 'page' ? 'pyPageHelp' : b.how === 'uf2' ? 'pyUf2Help' : port ? 'pyEspHelp' : 'needPort')}</span>}{busy && <span className="dim">{Object.values(progress)[0]?.text || t('working')}</span>}<div className="rowx"><button className="btn main" disabled={!b || !!busy} onClick={go}>{busy ? t('working') : b?.how === 'page' ? t('pyPage') : `${t('install')}${b ? ` (${b.version})` : ''}`}</button><button className="btn" disabled={!!busy} onClick={close}>{t('dismiss')}</button></div></div>
  </div></div>;
}
