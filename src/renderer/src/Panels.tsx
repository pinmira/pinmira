import { PythonFiles } from './PythonView';
import { say, type LanguageItem } from '../../shared/lang';
import { mergeList } from '../../shared/merge';
import { SCALES } from '../../shared/scale';
import { route } from '../../shared/chips';
import { useEffect, useMemo, useRef, useState, type KeyboardEvent as ReactKeyboardEvent, type ReactNode } from 'react';
import type { Way } from '../../shared/chips';
import type { BoardReading, CommunityPack, FileNode, LibraryItem, PlatformItem, SearchHit, SymbolItem } from '../../shared/api';
import { percent, t, unreachable } from './i18n';
import { Icon, type IconName } from './icons';
import { combo, COMMANDS, keysOf, usable } from './keys';
import {
  afterPackagesChanged, call, guard, archive, includeLibrary, movedTabs, saveAs, openExample, openFile, openSketch, refreshSketch, saveDrafts, saveAll, saveSettings, selectBoard, selectPort, selectProgrammer, setOption, sure,
  toast, useStore, type Panel,
} from './store';

export const kb = (n: number) => (n < 1024 ? `${n} B` : n < 1024 * 1024 ? `${(n / 1024).toFixed(1)} KB` : `${(n / 1024 / 1024).toFixed(2)} MB`);
const IconButton = ({ icon, title, onClick }: { icon: IconName; title: string; onClick: () => void }) => <button className="ib" title={title} aria-label={title} onClick={onClick}><Icon name={icon} size={16} /></button>;
const Head = ({ title, children }: { title: string; children?: ReactNode }) => <div className="phead"><b>{title}</b><span>{children}</span></div>;

export async function openDialog() { const d = await guard(() => call('fs.openDialog')); if (d) await openSketch(d); }
export async function newPython() { const d = await guard(() => call('fs.newPython')); if (d) await openSketch(d); }
export async function newSketch() { const d = await guard(() => call('fs.newSketch')); if (d) await openSketch(d); }

// ---- files -----------------------------------------------------------------
type Edit = { dir: string; kind: 'file' | 'folder' | 'rename'; from?: string } | undefined;
function Files() {
  const { tree, sketch, active, python } = useStore();
  const [open, setOpen] = useState<Set<string>>(new Set());
  const [edit, setEdit] = useState<Edit>();
  const [menu, setMenu] = useState<{ x: number; y: number; node: FileNode }>(), [all, setAll] = useState(false);
  useEffect(() => { const f = () => setMenu(undefined); window.addEventListener('click', f); return () => window.removeEventListener('click', f); }, []);
  if (!sketch) return <><Head title={t('files')} /><div className="pad col"><p className="dim">{t('welcome')}</p><button className="btn main" onClick={openDialog}>{t('openFolder')}</button><button className="btn" onClick={newSketch}>{t('newSketch')}</button><button className="btn" onClick={newPython}>{t('newPython')}</button></div></>;
  const sep = sketch.includes('\\') ? '\\' : '/';
  const parent = (p: string) => p.slice(0, p.lastIndexOf(sep));
  const finish = async (name: string) => {
    const e = edit; setEdit(undefined);
    if (!e || !name.trim() || /[\\/:*?"<>|]/.test(name)) return;
    const target = e.dir + sep + name.trim();
    await guard(async () => {
      if (e.kind === 'rename') { if (target !== e.from) { await call('fs.rename', e.from!, target); movedTabs(e.from!, target); } } else await call('fs.create', target, e.kind === 'folder');
      await refreshSketch();
      if (e.kind === 'file') await openFile(target);
    });
  };
  const input = (value: string, depth: number) => <div className="node" style={{ paddingLeft: 10 + depth * 14 }}><input autoFocus defaultValue={value} placeholder={t('name')} onFocus={(e) => e.target.select()} onBlur={(e) => finish(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') e.currentTarget.blur(); if (e.key === 'Escape') setEdit(undefined); }} /></div>;
  const rows = (nodes: FileNode[], depth: number): ReactNode[] => nodes.flatMap((n) => {
    const isOpen = open.has(n.path);
    if (edit?.from === n.path) return [<div key={n.path}>{input(n.name, depth)}</div>];
    return [
      <button key={n.path} className={n.path === active ? 'node on' : 'node'} style={{ paddingLeft: 10 + depth * 14 }} title={n.path}
        onContextMenu={(e) => { e.preventDefault(); setMenu({ x: e.clientX, y: e.clientY, node: n }); }}
        onClick={() => { if (n.dir) setOpen((s) => { const c = new Set(s); if (!c.delete(n.path)) c.add(n.path); return c; }); else void openFile(n.path); }}>
        {n.dir ? <Icon name={isOpen ? 'down' : 'right'} size={13} /> : <i className="gap" />}<Icon name={n.dir ? 'folder' : 'file'} size={15} /><span>{n.name}</span>
      </button>,
      ...(n.dir && isOpen ? [...(edit && edit.dir === n.path && !edit.from ? [<div key="new">{input('', depth + 1)}</div>] : []), ...rows(n.children ?? [], depth + 1)] : []),
    ];
  });
  const begin = (kind: 'file' | 'folder', dir: string) => { if (dir !== sketch) setOpen((s) => new Set(s).add(dir)); setEdit({ kind, dir }); };
  return (
    <>
      <Head title={sketch.split(sep).pop()!}>
        <IconButton icon="newFile" title={t('newFile')} onClick={() => begin('file', sketch)} />
        <IconButton icon="newFolder" title={t('newFolder')} onClick={() => begin('folder', sketch)} />
        <IconButton icon="refresh" title={t('refresh')} onClick={refreshSketch} />
        <IconButton icon="files" title={t('openFolder')} onClick={openDialog} />
        <IconButton icon="more" title={t('projectMenu')} onClick={() => setAll((x) => !x)} />
      </Head>
      {all && <div className="pad col projmenu" onClick={() => setAll(false)}><button className="btn" onClick={newSketch}>{t('newSketch')}</button><button className="btn" onClick={newPython}>{t('newPython')}</button><button className="btn" onClick={() => guard(() => call('window.new'))}>{t('newWindow')}</button><button className="btn" onClick={() => saveAs()}>{t('saveAs')}</button><button className="btn" onClick={() => archive()}>{t('archive')}</button><button className="btn" onClick={() => guard(() => call('fs.reveal', sketch))}>{t('reveal')}</button></div>}
      <div className="scroll">{edit && edit.dir === sketch && !edit.from && input('', 0)}{rows(tree, 0)}</div>
      {python && <PythonFiles />}
      {menu && <div className="menu" style={{ left: menu.x, top: menu.y }}>
        {menu.node.dir && <><button onClick={() => begin('file', menu.node.path)}>{t('newFile')}</button><button onClick={() => begin('folder', menu.node.path)}>{t('newFolder')}</button></>}
        <button onClick={() => setEdit({ kind: 'rename', dir: parent(menu.node.path), from: menu.node.path })}>{t('rename')}</button>
        <button onClick={() => guard(async () => { if (!(await sure(`${menu.node.name}: ${t('deleteAsk')}`, t('del')))) return; await call('fs.trash', menu.node.path); movedTabs(menu.node.path); await refreshSketch(); })}>{t('del')}</button>
      </div>}
    </>
  );
}

// ---- search ----------------------------------------------------------------
function Search() {
  const { sketch, tree } = useStore();
  const [q, setQ] = useState(''), [regex, setRegex] = useState(false), [matchCase, setCase] = useState(false), [hits, setHits] = useState<SearchHit[]>([]), [to, setTo] = useState(''), [n, setN] = useState(0);
  const put = (file?: string) => guard(async () => {
    if (!(await saveAll())) return;
    const places = file ? hits.filter((h) => h.file === file).length : hits.length;
    if (!file && !(await sure(`${places}${hits.length === 1000 ? '+' : ''} ${t('replaceAsk')}`, t('replaceAll'), false))) return;
    const r = await call('fs.replace', sketch!, q, { regex, matchCase }, to, file);
    await refreshSketch(); setN((x) => x + 1); toast(`${r.files} ${t('replacedFiles')}, ${r.places} ${t('replacedPlaces')}`);
  });
  useEffect(() => {
    if (!sketch || !q) { setHits([]); return; }
    let live = true;
    const id = setTimeout(() => call('fs.search', sketch, q, { regex, matchCase }).then((h) => live && setHits(h), () => live && setHits([])), 200);
    return () => { live = false; clearTimeout(id); };
  }, [q, regex, matchCase, sketch, tree, n]);
  const groups = useMemo(() => Map.groupBy(hits, (h) => h.file), [hits]);
  return (
    <>
      <Head title={t('search')} />
      <div className="pad col"><input autoFocus value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('searchIn')} /><div className="rowx nowrap"><input value={to} onChange={(e) => setTo(e.target.value)} placeholder={t('replaceWith')} aria-label={t('replaceWith')} /><button className="btn" disabled={!hits.length} onClick={() => put()}>{t('replaceAll')}</button></div>
        <label><input type="checkbox" checked={matchCase} onChange={(e) => setCase(e.target.checked)} />{t('matchCase')}</label>
        <label><input type="checkbox" checked={regex} onChange={(e) => setRegex(e.target.checked)} />{t('regex')}</label>
        {q && <span className="dim">{hits.length ? `${hits.length} ${t('results')}` : t('noResults')}</span>}</div>
      <div className="scroll">{[...groups].map(([file, list]) => <div key={file}><div className="group filehead" title={file}><span className="grow">{file.split(/[\\/]/).pop()}</span><button className="btn small" onClick={() => put(file)}>{t('replaceHere')}</button></div>
        {list.map((h) => <button key={h.line} className="hit" onClick={() => openFile(h.file, h.line)}><i>{h.line}</i>{h.text}</button>)}</div>)}</div>
    </>
  );
}

// ---- boards ----------------------------------------------------------------
function Boards() {
  const { details, fqbn, programmer, progress, engine, result, info, useProfile, sketch, picker, busy, port } = useStore();
  const [list, setList] = useState<PlatformItem[]>([]), [q, setQ] = useState(''), [name, setName] = useState('default');
  const load = async () => { const p = await guard(() => call('platforms.list')); if (p) setList(p); };
  useEffect(() => { if (engine.status === 'ready') void load(); }, [engine.status]);
  const run = async (f: () => Promise<unknown>) => { await guard(f); await load(); await afterPackagesChanged(); };
  const shown = useMemo(() => {
    const s = q.toLowerCase();
    return list.filter((p) => !s || [p.id, p.name, p.maintainer, ...p.boards].some((x) => x.toLowerCase().includes(s)))
      .sort((a, b) => Number(!!b.installed) - Number(!!a.installed) || Number(a.deprecated) - Number(b.deprecated) || a.name.localeCompare(b.name));
  }, [list, q]);
  const pin = (name: string) => guard(async () => {
    const r = await call('sketch.pin', { sketch: sketch!, fqbn: result!.fqbn, name, libraries: result!.libraries, platforms: result!.platforms });
    await refreshSketch();
    useStore.setState({ useProfile: true });
    toast(`${t('pinned')}: ${name}${r.added.length ? ` · ${r.added.join(', ')}` : ''}`);
    if (r.skipped.length) toast(`${t('pinSkipped')}: ${r.skipped.join('; ')}`, true);
  });
  const active = info?.profiles.find((p) => p.name === info.defaultProfile);
  const burn = () => { void guard(async () => {
    if (!(await sure(t('bootAsk'), t('boot')))) return;
    useStore.setState({ busy: 'upload', bottom: 'output', output: [] });
    try { await call('build.bootloader', { fqbn, port, programmer }); toast(t('bootOk')); } finally { useStore.setState({ busy: '' }); }
  }); };
  return (
    <>
      <Head title={t('boards')}><IconButton icon="refresh" title={t('updateIndex')} onClick={() => run(async () => { const w = await call('index.update'); if (w.length) toast(unreachable(w.slice(0, 3).join('\n')), true); })} /></Head>
      <div className="scroll">
        <div className="pad col">
          <button className="btn main" onClick={() => useStore.setState({ picker: !picker })}>{details?.name ?? t('selectBoard')}</button>
          {details && <code className="dim wrap">{fqbn}</code>}
        </div>
        {details && (details.options.length > 0 || details.programmers.length > 0) && <details className="sec"><summary>{t('options')}</summary><div className="pad col">
          {details.options.map((o) => <label key={o.option} className="col"><span className="dim">{o.label}</span><select value={o.values.find((v) => v.selected)?.value} onChange={(e) => setOption(o.option, e.target.value)}>{o.values.map((v) => <option key={v.value} value={v.value}>{v.label}</option>)}</select></label>)}
          {details.programmers.length > 0 && <label className="col"><span className="dim">{t('programmer')}</span><select value={programmer} onChange={(e) => selectProgrammer(e.target.value)}><option value="">{t('none')}</option>{details.programmers.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}</select></label>}
          {programmer && <button className="btn" disabled={!!busy} title={t('bootHelp')} onClick={burn}>{t('boot')}</button>}
        </div></details>}
        <Connected />
        {fqbn && <ChipContent />}
        {/^arduino:(mbed_nano:nanorp2040connect|megaavr:uno2018|renesas_portenta:portenta_c33|renesas_uno:unor4wifi|samd:(mkrwifi1010|nano_33_iot))\b/.test(fqbn) && <WifiModule />}
        {sketch && info && <Flags key={sketch + info.flags} sketch={sketch} flags={info.flags} />}
        {sketch && <DataFolder />}
        {sketch && <details className="sec"><summary>{t('versions')}{active && <em>{active.name}</em>}</summary><div className="pad col">
          <p className="dim">{t('pinHelp')}</p>
          {active && <><ul className="plain">{[...active.platforms, ...active.libraries].map((x) => <li key={x}>{x}</li>)}</ul>
            <label><input type="checkbox" checked={useProfile} onChange={(e) => useStore.setState({ useProfile: e.target.checked })} />{t('useProfile')}</label></>}
          {!result ? <p className="dim">{t('pinFirst')}</p> : active ? <><button className="btn" disabled={!!busy || result.profile === active.name} onClick={() => pin(active.name)}><Icon name="pin" size={14} />{t('pinRenew')}</button><small className="dim">{t('pinRenewHelp')}</small></> : <div className="rowx"><input value={name} aria-label={t('profileName')} onChange={(e) => setName(e.target.value.replace(/[^\w.-]/g, ''))} /><button className="btn" disabled={!name} onClick={() => pin(name)}><Icon name="pin" size={14} />{t('pinNow')}</button></div>}
        </div></details>}
        <div className="group">{t('packages')}</div>
        <div className="pad"><input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('findPackage')} /></div>
        {shown.map((p) => <Package key={p.id} title={p.name} sub={`${p.id} · ${p.maintainer}`} text={p.boards.slice(0, 12).join(', ') + (p.boards.length > 12 ? ` +${p.boards.length - 12}` : '')} old={p.deprecated}
          installed={p.installed} latest={p.latest} versions={p.versions} progress={progress['platform:' + p.id]} hint={driverHint()}
          onInstall={(v) => run(() => call('platforms.install', p.id, v))} onRemove={() => run(() => call('platforms.remove', p.id))} />)}
      </div>
    </>
  );
}

/** Firmware and certificates of the wireless module on boards such as the Uno R4 WiFi and the Nano 33 IoT. */
function WifiModule() {
  const { fqbn, port, busy } = useStore(), [open, setOpen] = useState(false), [list, setList] = useState<{ module: string; version: string; latest: boolean }[]>(), [pick, setPick] = useState(''), [hosts, setHosts] = useState('');
  useEffect(() => { if (open) void guard(async () => { const l = await call('wifi.versions', fqbn); setList(l); const best = l.find((x) => x.latest) ?? l[0]; setPick(best ? `${best.module}@${best.version}` : ''); }); }, [open, fqbn]);
  const write = (a: { firmware?: string; hosts?: string[] }) => guard(async () => {
    if (!(await sure(t('wifiAsk'), t('wifiWrite')))) return;
    useStore.setState({ busy: 'upload', bottom: 'output', output: [] });
    try { await call('wifi.write', { fqbn, port, ...a }); toast(t('wifiDone')); } finally { useStore.setState({ busy: '' }); }
  });
  return <details className="sec" onToggle={(e) => setOpen(e.currentTarget.open)}><summary>{t('wifi')}</summary><div className="pad col"><p className="dim">{t('wifiHelp')}</p>
    {!list ? <span className="dim">{t('working')}</span> : <div className="rowx"><select aria-label={t('wifi')} value={pick} onChange={(e) => setPick(e.target.value)}>{list.map((x) => <option key={x.module + x.version} value={`${x.module}@${x.version}`}>{x.module} {x.version}{x.latest ? ` (${t('newest')})` : ''}</option>)}</select><button className="btn" disabled={!pick || !port || !!busy} onClick={() => write({ firmware: pick })}>{t('wifiWrite')}</button></div>}
    <label className="col"><span className="dim">{t('wifiHosts')}</span><input value={hosts} placeholder="arduino.cc, example.com" onChange={(e) => setHosts(e.target.value)} /></label><button className="btn" disabled={!hosts.trim() || !port || !!busy} onClick={() => write({ hosts: hosts.split(/[,\s]+/).filter(Boolean) })}>{t('wifiCerts')}</button>{!port && <span className="dim">{t('noPort')}</span>}
  </div></details>;
}
/** Reads out what is on the connected board, and writes it back. */
function ChipContent() {
  const { fqbn, port, sketch, busy, settings, details, programmer } = useStore(), [r, setR] = useState<BoardReading>();
  useEffect(() => setR(undefined), [fqbn, port]);
  const work = (f: () => Promise<void>) => guard(async () => { useStore.setState({ busy: 'upload', bottom: 'output', output: [] }); try { await f(); } finally { useStore.setState({ busy: '' }); } });
  const way = details && route(details.properties), closed = way?.ways[0] === 'none', off = !!busy || !fqbn || closed, a = { fqbn, port, sketch: sketch ?? '', programmer };
  return <details className="sec"><summary>{t('chip')}</summary><div className="pad col"><p className="dim">{t('chipHelp')}</p>{way && <ReadWay way={programmer && way.core === 'avr' ? 'isp' : way.ways[0]} />}
    <div className="rowx"><button className="btn" disabled={off} onClick={() => work(async () => setR(await call('chip.read', a)))}>{t('chipRead')}</button><button className="btn" disabled={off || way?.ways[0] === 'pic32'} onClick={async () => { if (await sure(`${port || details?.name}: ${t('chipWriteAsk')}`, t('chipWrite'))) void work(async () => { if (await call('chip.write', a)) toast(t('chipWritten')); }); }}>{t('chipWrite')}</button></div>
    {r && <div className="chipbox">{r.size > 0 && <b>{kb(r.size)} {t('chipProgram')}</b>}
      {r.python && <><p className="good">{t('chipPython')} <b>{r.python.files}</b> {t('chipFiles')}</p><button className="btn main" onClick={() => guard(() => call('fs.reveal', r.python!.dir))}>{t('chipPythonOpen')}</button></>}
      {r.source ? <><p className="good">{t(r.kind === 'attached' ? 'chipAttached' : 'chipRemembered')} <b>{r.source.name}</b>, {new Date(r.source.time).toLocaleString()}, {r.source.files} {t('chipFiles')}</p><button className="btn main" onClick={() => guard(async () => openSketch(await call('chip.source', r.file)))}>{t('chipOpen')}</button></> : !r.python && <p className="dim">{t('chipNoSource')}</p>}
      <div className="rowx"><button className="btn" onClick={() => guard(() => call('fs.reveal', r.dir))}>{t('reveal')}</button>{r.listing && <button className="btn" onClick={() => openFile(r.listing!)}>{t('chipListing')}</button>}</div>
      {r.texts.length > 0 && <details><summary>{t('chipTexts')}<em>{r.texts.length}</em></summary><pre className="wrap">{r.texts.join('\n')}</pre></details>}</div>}
    <label><input type="checkbox" checked={!!settings?.attachSource} onChange={(e) => saveSettings({ attachSource: e.target.checked })} />{t('attach')}</label><small className="dim">{t('attachHelp')}</small>
  </div></details>;
}
/** How the selected board is read, with a drawing where something has to be connected. */
function ReadWay({ way }: { way: Way }) {
  const pin = (y: number, a: string, b: string, c: string) => <g key={a}><path d={`M118 ${y}H214`} stroke={c} strokeWidth="2.5" /><circle cx="118" cy={y} r="3.5" fill={c} /><circle cx="214" cy={y} r="3.5" fill={c} /><text x="110" y={y + 4} textAnchor="end">{a}</text><text x="222" y={y + 4}>{b}</text></g>;
  return <div className={'readway' + (way === 'none' ? ' none' : '')}><b>{t(`way_${way}`)}</b><span>{t(`way_${way}_how`)}</span>
    {way === 'stm32' && <details><summary>{t('stmHelp')}</summary><svg viewBox="0 0 330 176" role="img" aria-label={t('stmHelp')}>
      <rect x="8" y="8" width="112" height="112" rx="8" className="part" /><rect x="212" y="8" width="110" height="112" rx="8" className="part" /><text x="18" y="27" className="name">{t('stmAdapter')}</text><text x="222" y="27" className="name">STM32</text>
      {pin(50, 'TX', 'PA10 (RX)', 'var(--accent)')}{pin(74, 'RX', 'PA9 (TX)', 'var(--good)')}{pin(98, 'GND', 'GND', 'var(--dim)')}
      <g transform="translate(212 130)"><rect width="110" height="38" rx="6" className="part" /><text x="10" y="24">BOOT0</text><rect x="62" y="10" width="38" height="18" rx="4" fill="none" stroke="var(--accent)" strokeWidth="2" /><circle cx="72" cy="19" r="3" fill="var(--accent)" /><circle cx="90" cy="19" r="3" fill="var(--accent)" /></g><text x="200" y="153" textAnchor="end">{t('stmBoot')}</text>
    </svg><ol>{(['stm1', 'stm2', 'stm3', 'stm4'] as const).map((k) => <li key={k}>{t(k)}</li>)}</ol></details>}</div>;
}
/** What the connected board says about itself. */
function Connected() {
  const { ports, port } = useStore(), p = ports.find((x) => x.address === port);
  if (!p) return null;
  const rows: [string, string][] = [[t('port'), `${p.label} (${p.protocolLabel})`], [t('boards'), p.boards.map((b) => b.name).join(', ') || t('unknownBoard')], ...Object.entries(p.properties).filter(([, v]) => v).map(([k, v]): [string, string] => [{ vid: 'VID', pid: 'PID', serialNumber: t('serialNumber') }[k] ?? k, v])];
  return <details className="sec"><summary>{t('boardInfo')}</summary><div className="pad col"><dl className="info">{rows.map(([k, v]) => <div key={k}><dt>{k}</dt><dd>{v}</dd></div>)}</dl><button className="btn" onClick={() => { void call('app.copy', rows.map((r) => r.join(': ')).join('\n')).then(() => toast(t('copied'))); }}>{t('copy')}</button></div></details>;
}
function Flags({ sketch, flags }: { sketch: string; flags: string }) {
  const [v, setV] = useState(flags);
  return <details className="sec"><summary>{t('flags')}{flags && <em>{flags}</em>}</summary><div className="pad col">
    <p className="dim">{t('flagsHelp')}</p>
    <input value={v} aria-label={t('flags')} placeholder="-DDEBUG=1 -Wextra" spellCheck={false} onChange={(e) => setV(e.target.value)} />
    <button className="btn" disabled={v.trim() === flags} onClick={() => guard(async () => { await call('sketch.flags', sketch, v); await refreshSketch(); toast(t('saved')); })}>{t('apply')}</button>
  </div></details>;
}
/** Writes the project's "data" folder to the file system of ESP and RP2040 boards. */
function DataFolder() {
  const { tree, result, port, sketch, busy, details } = useStore(), have = tree.some((n) => n.dir && n.name === 'data'), p = details?.properties;
  if (!p || (p['build.spiffs_start'] === undefined && p['build.fs_start'] === undefined && !/^esp32/.test(p['build.mcu'] ?? ''))) return null;
  const ready = result && result.fqbn === useStore.getState().fqbn;
  const send = (imageOnly: boolean) => guard(async () => {
    useStore.setState({ busy: 'upload', bottom: 'output', output: [] });
    try { const r = await call('build.data', { sketch: sketch!, port, buildPath: result!.buildPath, properties: result!.properties, imageOnly }); toast(imageOnly ? `${t('saved')}: ${r.image} (${kb(r.size)})` : t('dataOk')); } finally { useStore.setState({ busy: '' }); }
  });
  return <details className="sec"><summary>{t('dataFolder')}</summary><div className="pad col">
    <p className="dim">{t(!have ? 'dataNone' : !ready ? 'dataBuild' : 'dataHelp')}</p>
    <div className="rowx"><button className="btn" disabled={!have || !ready || !!busy || !port} onClick={() => send(false)}>{t('dataSend')}</button><button className="btn" disabled={!have || !ready || !!busy} onClick={() => send(true)}>{t('dataImage')}</button></div>
  </div></details>;
}

/** Some packages install a USB driver, and Windows then asks for permission out of the blue. */
const driverHint = () => (navigator.userAgent.includes('Windows') ? t('driverHint') : undefined);
function Package(p: { title: string; sub: string; text: string; old?: boolean; installed: string; latest: string; versions: string[]; progress?: { text: string; percent: number }; hint?: string; onInstall: (v: string) => void; onRemove: () => void; children?: ReactNode }) {
  const [v, setV] = useState('');
  const pick = v || p.latest || p.versions[0] || '';
  return (
    <div className="pkg">
      <div className="ptitle"><b>{p.title}</b>{p.installed && <em>{p.installed}</em>}{p.old && <em className="old">{t('deprecated')}</em>}</div>
      <div className="dim">{p.sub}</div><div className="ptext">{p.text}</div>
      {p.progress ? <><div className="prog"><i style={{ width: `${p.progress.percent}%` }} /><span>{p.progress.text || t('working')}</span></div>{p.hint && <p className="dim hint">{p.hint}</p>}</> :
        <div className="rowx">
          {p.versions.length > 0 && <select aria-label={t('versions')} value={pick} onChange={(e) => setV(e.target.value)}>{p.versions.map((x) => <option key={x}>{x}</option>)}</select>}
          {p.versions.length > 0 && pick !== p.installed && <button className="btn" onClick={() => p.onInstall(pick)}>{p.installed && pick === p.latest ? t('update') : t('install')}</button>}
          {p.installed && <button className="btn" onClick={async () => { if (await sure(`${p.title}: ${t('removeAsk')}`, t('remove'))) p.onRemove(); }}>{t('remove')}</button>}
          {p.children}
        </div>}
    </div>
  );
}

// ---- libraries -------------------------------------------------------------
const TOPICS: Record<string, string> = { Communication: 'Haberleşme', 'Data Processing': 'Veri işleme', 'Data Storage': 'Veri saklama', 'Device Control': 'Cihaz denetimi', Display: 'Ekran', Other: 'Diğer', Sensors: 'Algılayıcı', 'Signal Input/Output': 'Sinyal giriş çıkış', Timing: 'Zamanlama', Uncategorized: 'Konusu yok' };
const topicName = (x: string) => say(TOPICS[x] ?? x, x);
function Libraries() {
  const { progress, engine } = useStore();
  const [q, setQ] = useState(''), [only, setOnly] = useState(true), [list, setList] = useState<LibraryItem[]>([]), [n, setN] = useState(0), [topic, setTopic] = useState(''), [alone, setAlone] = useState(false), wanted = useStore((s) => s.findLibrary), [old, setOld] = useState<{ name: string; installed: string; latest: string }[]>([]);
  useEffect(() => { if (engine.status === 'ready') call('libs.updates').then(setOld, () => {}); }, [n, engine.status]);
  const updateAll = async () => { for (const l of old) if (!(await guard(async () => { await call('libs.install', l.name, l.latest); return true; }))) break; setN((x) => x + 1); };
  useEffect(() => {
    if (engine.status !== 'ready') return;
    let live = true;
    const id = setTimeout(async () => {
      const r = await guard(() => (only ? call('libs.installed') : call('libs.search', q)));
      if (live && r) setList(only ? r.filter((l) => (l.name + l.sentence).toLowerCase().includes(q.toLowerCase())) : r);
    }, 250);
    return () => { live = false; clearTimeout(id); };
  }, [q, only, n, engine.status]);
  const run = async (f: () => Promise<unknown>) => { await guard(f); setN((x) => x + 1); };
  useEffect(() => { if (wanted) { setOnly(false); setTopic(''); setQ(wanted); useStore.setState({ findLibrary: undefined }); } }, [wanted]);
  const topics = [...new Set(list.map((l) => l.category).filter(Boolean))].sort(), shown = list.filter((l) => !topic || l.category === topic);
  return (
    <>
      <Head title={t('libraries')}><button className="btn small" onClick={() => run(() => call('libs.installZip'))}>{t('zip')}</button></Head>
      <div className="pad col"><input value={q} placeholder={t('findLibrary')} onChange={(e) => { setQ(e.target.value); if (e.target.value && only) setOnly(false); }} />
        <label><input type="checkbox" checked={only} onChange={(e) => setOnly(e.target.checked)} />{t('onlyInstalled')}</label><label title={t('aloneHelp')}><input type="checkbox" checked={alone} onChange={(e) => setAlone(e.target.checked)} />{t('alone')}</label>
        {(topics.length > 1 || topic) && <select aria-label={t('topic')} value={topic} onChange={(e) => setTopic(e.target.value)}><option value="">{t('allTopics')}</option>{topics.map((x) => <option key={x} value={x}>{topicName(x)}</option>)}</select>}
        {old.length > 0 && <div className="warnbox flat"><span className="grow">{old.length} {t('libOld')}: {old.slice(0, 4).map((l) => `${l.name} ${l.latest}`).join(', ')}{old.length > 4 && '…'}</span><button className="btn small" onClick={updateAll}>{t('libUpdate')}</button></div>}</div>
      <div className="scroll">
        {shown.map((l) => <Package key={l.name} title={l.name} sub={[l.author.replace(/<[^>]*>/g, '').trim(), l.license].filter(Boolean).join(' · ')} text={l.sentence} installed={l.installed} latest={l.latest} versions={l.versions}
          progress={progress['lib:' + l.name]} onInstall={(v) => run(() => call('libs.install', l.name, v, alone))} onRemove={() => run(() => call('libs.remove', l.name))}>
          {l.website && <button className="btn" onClick={() => call('shell.open', l.website)}>{t('website')}</button>}
          {l.installed && l.includes.length > 0 && <button className="btn" title={l.includes.join(', ')} onClick={() => includeLibrary(l.includes)}>{t('include')}</button>}
          {l.examples.length > 0 && <select aria-label={t('examples')} value="" onChange={(e) => void openExample(e.target.value)}><option value="">{t('examples')}</option>{l.examples.map((x) => <option key={x} value={x}>{x.split(/[\\/]/).pop()}</option>)}</select>}
        </Package>)}
        {!shown.length && <p className="pad dim">{t('noResults')}</p>}{list.length === 200 && <p className="pad dim">{t('moreHint')}</p>}
      </div>
    </>
  );
}

// ---- flash and RAM ---------------------------------------------------------
const ownerName = (o: string) => (o === 'sketch' ? t('sketch') : o === 'core' ? t('core') : o === 'toolchain' ? t('toolchain') : o);
export function Meter({ label, size, max, before }: { label: string; size: number; max: number; before?: number }) {
  const pct = max ? (100 * size) / max : 0, d = before === undefined ? 0 : size - before;
  return <div className="meter"><div><b>{label}</b><span>{kb(size)}{max > 0 && ` / ${kb(max)} · ${percent(pct.toFixed(1))}`}</span></div>
    <div className="bar"><i className={pct > 90 ? 'bad' : pct > 75 ? 'mid' : ''} style={{ width: `${Math.min(pct, 100)}%` }} /></div>
    {d !== 0 && <small className={d > 0 ? 'up' : 'dn'}>{d > 0 ? '+' : '−'}{Math.abs(d)} B {t('change')}</small>}</div>;
}
function Memory() {
  const { result, previous, symbols, symbolError } = useStore();
  const [kind, setKind] = useState<'flash' | 'ram'>('flash'), [q, setQ] = useState(''), [owner, setOwner] = useState('');
  const of = (s: SymbolItem) => s.kind === 'both' || s.kind === kind;
  const list = useMemo(() => (symbols ?? []).filter(of), [symbols, kind]);
  const groups = useMemo(() => { const m = new Map<string, number>(); for (const s of list) m.set(s.owner, (m.get(s.owner) ?? 0) + s.size); return [...m].sort((a, b) => b[1] - a[1]); }, [list]);
  // One function can hold code of several owners after link-time optimisation.
  const twice = useMemo(() => { const seen = new Set<string>(), two = new Set<string>(); for (const s of list) (seen.has(s.name) ? two : seen).add(s.name); return two; }, [list]);
  if (!result) return <><Head title={t('memory')} /><p className="pad dim">{t('noBuild')}</p></>;
  const top = groups[0]?.[1] ?? 1;
  const shown = list.filter((s) => (!owner || s.owner === owner) && s.name.toLowerCase().includes(q.toLowerCase())).slice(0, 300);
  return (
    <>
      <Head title={t('memory')}><Export /></Head>
      <div className="pad col">{result.sections.map((s) => <Meter key={s.name} label={s.name === 'text' ? 'Flash' : s.name === 'data' ? 'RAM' : s.name} size={s.size} max={s.max} before={previous?.sections.find((x) => x.name === s.name)?.size} />)}</div>
      {symbolError ? <p className="pad dim">{t('noSymbols')}</p> : !symbols ? <p className="pad dim">{t('working')}</p> : <>
        <div className="pad seg"><button className={kind === 'flash' ? 'on' : ''} onClick={() => setKind('flash')}>Flash</button><button className={kind === 'ram' ? 'on' : ''} onClick={() => setKind('ram')}>RAM</button></div>
        <div className="scroll">
          <div className="group">{t('bySource')}</div>
          {groups.map(([g, n]) => <button key={g} className={owner === g ? 'share on' : 'share'} onClick={() => setOwner(owner === g ? '' : g)}><span>{ownerName(g)}</span><em>{kb(n)}</em><i style={{ width: `${(100 * n) / top}%` }} /></button>)}
          <div className="group">{t('symbols')}</div>
          <div className="pad"><input value={q} onChange={(e) => setQ(e.target.value)} placeholder={t('filter')} /></div>
          {shown.map((s, i) => <div key={i} className="sym" title={`${s.name}\n${ownerName(s.owner)}`}><span>{s.name}{twice.has(s.name) && <i className="dim"> · {ownerName(s.owner)}</i>}</span><em>{kb(s.size)}</em></div>)}
        </div></>}
    </>
  );
}

/** Copies the finished program into the project folder, for other tools or for a colleague. */
function Export() {
  const { result, sketch } = useStore();
  if (!result?.ok || !sketch) return null;
  return <button className="btn small" title={t('exportHelp')} onClick={() => guard(async () => { const r = await call('build.export', { sketch, fqbn: result.fqbn, buildPath: result.buildPath }); toast(`${t('exported')}: ${r.dir}`); await refreshSketch(); })}>{t('export')}</button>;
}
/** Click a shortcut, press the new keys. Each key can only have one meaning. */
function Shortcuts() {
  const keys = useStore((s) => s.settings?.keys) ?? {}, [at, setAt] = useState<string>();
  const record = (id: string, e: ReactKeyboardEvent) => {
    e.preventDefault(); e.stopPropagation();
    const c = combo(e.nativeEvent);
    if (!c) return;
    if (c === 'Esc') { setAt(undefined); return; }
    if (c === 'Del' || c === 'Backspace') { void saveSettings({ keys: { ...keys, [id]: '' } }); setAt(undefined); return; }
    if (!usable(c)) { toast(t('keyNeeds'), true); return; }
    const other = COMMANDS.find((x) => x.id !== id && keysOf(x.id) === c);
    void saveSettings({ keys: { ...keys, [id]: c, ...(other ? { [other.id]: '' } : {}) } }); setAt(undefined);
    if (other) toast(`${t('keyTaken')}: ${t(other.label)}`);
  };
  return <details className="sec keysec"><summary>{t('shortcuts')}{Object.keys(keys).length > 0 && <em>{Object.keys(keys).length}</em>}</summary><p className="dim">{t('keysHelp')}</p>
    {COMMANDS.map((c) => <div key={c.id} className="keyrow"><span>{t(c.label)}</span><button data-record="" className={at === c.id ? 'btn small rec' : 'btn small'} onClick={(e) => { setAt(c.id); e.currentTarget.focus(); }} onBlur={() => setAt(undefined)} onKeyDown={(e) => { if (at === c.id) record(c.id, e); }}>{at === c.id ? t('pressKeys') : keysOf(c.id) || '–'}</button></div>)}
    {Object.keys(keys).length > 0 && <button className="btn" onClick={() => saveSettings({ keys: {} })}>{t('keysReset')}</button>}</details>;
}
function About() {
  const [info, setInfo] = useState<{ version: string; repository?: string }>(), [state, setState] = useState<'' | 'busy' | 'none' | { version: string; url: string; canInstall: boolean }>('');
  useEffect(() => { void call('app.info').then(setInfo); }, []);
  const look = async () => { setState('busy'); const r = await guard(() => call('app.update')); setState(r === undefined ? '' : r ?? 'none'); };
  return <><div>Pinmira {info?.version}</div>
    <div className="rowx"><button className="btn" onClick={() => guard(() => call('app.guide'))}>{t('guide')}</button><button className="btn" onClick={() => guard(() => call('app.licences'))}>{t('licences')}</button>{info?.repository && <button className="btn" disabled={state === 'busy'} onClick={look}>{t('findUpdate')}</button>}</div>
    {state === 'none' && <span className="dim">{t('upToDate')}</span>}{typeof state === 'object' && <button className="btn main" onClick={() => guard(async () => { if (!state.canInstall) { await call('shell.open', state.url); return; } if (await sure(`${t('newVersion')} ${state.version}. ${t('installAsk')}`, t('installNow'), false)) { await saveDrafts(); await call('app.install'); } })}>{t('newVersion')} {state.version}</button>}</>;
}

/** Keeps what is being typed; a valid number is used at once, anything else goes back when the box is left. */
function NumberInput({ min, max, value, set }: { min: number; max: number; value: number; set: (n: number) => void }) {
  const [text, setText] = useState(String(value));
  useEffect(() => setText(String(value)), [value]);
  return <input type="number" min={min} max={max} value={text} onChange={(e) => { setText(e.target.value); const n = Math.round(Number(e.target.value)); if (e.target.value && n >= min && n <= max && n !== value) set(n); }} onBlur={() => setText(String(value))} />;
}

// ---- settings --------------------------------------------------------------
function SettingsPanel() {
  const { settings: s, engine } = useStore();
  const [langs, setLangs] = useState<LanguageItem[]>([]); useEffect(() => { void call('lang.list').then(setLangs); }, []);
  const [data, setData] = useState(s?.dataDir ?? ''), [user, setUser] = useState(s?.userDir ?? ''), [urls, setUrls] = useState(s?.urls.join('\n') ?? ''), stored = useRef(s?.urls ?? []);
  // Settings can change elsewhere while this page is open, as when a community package is added.
  useEffect(() => setData(s?.dataDir ?? ''), [s?.dataDir]); useEffect(() => setUser(s?.userDir ?? ''), [s?.userDir]);
  useEffect(() => { const old = stored.current, now = s?.urls ?? []; stored.current = now; if (old.join() !== now.join()) setUrls((v) => mergeList(old, now, v.split(/\s+/).filter(Boolean)).join('\n')); }, [s?.urls]);
  if (!s) return null;
  const list = urls.split(/\s+/).filter(Boolean);
  const dirty = data !== s.dataDir || user !== s.userDir || list.join() !== s.urls.join();
  const check = (k: 'suggest' | 'tellUpdate' | 'verbose' | 'verifyUpload' | 'simpleMode' | 'codeCheck' | 'autoSave', label: string) => <label><input type="checkbox" checked={s[k]} onChange={(e) => saveSettings({ [k]: e.target.checked })} />{label}</label>;
  return (
    <>
      <Head title={t('settings')} />
      <div className="scroll pad col">
        <label className="col"><span className="dim">{t('language')}</span><select value={s.language} onChange={(e) => saveSettings({ language: e.target.value })}>{langs.map((x) => <option key={x.id} value={x.id}>{x.name}</option>)}</select></label>{!/^(tr|en)$/.test(s.language) && <small className="dim">{t('langDraft')}</small>}<button className="btn small" onClick={() => guard(() => call('lang.folder'))}>{t('langFolder')}</button>
        <label className="col"><span className="dim">{t('theme')}</span><select value={s.theme} onChange={(e) => saveSettings({ theme: e.target.value as typeof s.theme })}><option value="system">{t('themeSystem')}</option><option value="dark">{t('dark')}</option><option value="light">{t('light')}</option><option value="contrast">{t('contrast')}</option><option value="contrast-light">{t('contrastLight')}</option></select></label>
        <label className="col"><span className="dim">{t('fontSize')}</span><NumberInput min={9} max={32} value={s.fontSize} set={(fontSize) => saveSettings({ fontSize })} /></label>
        <label className="col"><span className="dim">{t('uiScale')}</span><select value={s.uiScale} title="Ctrl + / Ctrl - / Ctrl 0" onChange={(e) => saveSettings({ uiScale: Number(e.target.value) })}><option value={0}>{t('uiAuto')}</option>{SCALES.map((x) => <option key={x} value={x}>{percent(x)}</option>)}</select></label>
        {check('simpleMode', t('simple'))}<small className="dim">{t('simpleHelp')}</small>
        <label className="col"><span className="dim">{t('warnings')}</span><select value={s.warnings} onChange={(e) => saveSettings({ warnings: e.target.value as typeof s.warnings })}><option value="none">{t('wNone')}</option><option value="default">{t('wDefault')}</option><option value="more">{t('wMore')}</option><option value="all">{t('wAll')}</option></select></label>
        {check('autoSave', t('autoSave'))}{check('suggest', t('suggest'))}{check('tellUpdate', t('tellUpdate'))}{check('codeCheck', t('codeCheck'))}<small className="dim">{t('codeCheckHelp')}</small>{check('verbose', t('verbose'))}{check('verifyUpload', t('verify'))}
        <label className="col"><span className="dim">{t('logSplit')}</span><NumberInput min={0} max={10000} value={s.logSplit} set={(logSplit) => saveSettings({ logSplit })} /></label>
        <hr />
        <label className="col"><span className="dim">{t('dataDir')}</span><input value={data} onChange={(e) => setData(e.target.value)} /></label>
        <label className="col"><span className="dim">{t('userDir')}</span><input value={user} onChange={(e) => setUser(e.target.value)} /></label>
        <label className="col"><span className="dim">{t('template')}</span><input defaultValue={s.template} placeholder="template.ino" onBlur={(e) => { if (e.target.value.trim() !== s.template) void saveSettings({ template: e.target.value.trim() }); }} /></label>
        <label className="col"><span className="dim">{t('urls')}</span><textarea rows={8} value={urls} onChange={(e) => setUrls(e.target.value)} /></label>
        <button className="btn main" disabled={!dirty || !data.trim() || !user.trim()} onClick={() => guard(async () => { await saveSettings({ dataDir: data.trim(), userDir: user.trim(), urls: list }); await call('engine.restart'); toast(t('saved')); })}>{t('apply')}</button>
        <hr />
        <Shortcuts />
        <hr />
        <About />
        <div>{t('engine')}: arduino-cli {engine.version} · {t(engine.status)}</div>
        <button className="btn" onClick={() => guard(() => call('engine.restart'))}>{t('restart')}</button>
        {engine.message && <details><summary>{t('engineNotes')}</summary><pre className="wrap">{unreachable(engine.message)}</pre></details>}
      </div>
    </>
  );
}

export const PANELS: { id: Panel; icon: IconName; simple: boolean; view: () => ReactNode }[] = [
  { id: 'files', icon: 'files', simple: true, view: Files }, { id: 'search', icon: 'search', simple: true, view: Search },
  { id: 'boards', icon: 'boards', simple: true, view: Boards }, { id: 'libraries', icon: 'libraries', simple: true, view: Libraries },
  { id: 'memory', icon: 'memory', simple: false, view: Memory },
];
export const SETTINGS = { id: 'settings' as Panel, icon: 'settings' as IconName, simple: true, view: SettingsPanel };

// ---- board picker ----------------------------------------------------------
export function BoardPicker() {
  const { boards, ports, port, fqbn, progress, engine } = useStore();
  const [q, setQ] = useState(''), [platforms, setPlatforms] = useState<PlatformItem[]>([]), [installing, setInstalling] = useState('');
  useEffect(() => { if (engine.status === 'ready') call('platforms.list').then(setPlatforms, () => {}); }, [engine.status, engine.message, boards]);
  const close = () => useStore.setState({ picker: false });
  // Works wherever the focus is; a question on top of this window is answered first.
  useEffect(() => { const f = (e: KeyboardEvent) => { if (e.key === 'Escape' && !useStore.getState().ask) close(); }; window.addEventListener('keydown', f, true); return () => window.removeEventListener('keydown', f, true); }, []);
  const words = q.toLowerCase().split(/\s+/).filter(Boolean);
  const list = useMemo(() => boards.filter((b) => words.every((w) => `${b.name} ${b.fqbn} ${b.platform}`.toLowerCase().includes(w))).slice(0, 150), [boards, q]);
  const found = ports.flatMap((p) => p.boards.map((b) => ({ ...b, port: p })));
  const choose = async (f: string, p?: string) => { close(); if (p) await useStore.setState({ port: p }); await selectBoard(f); };
  // Boards whose package is not installed yet can be found and installed right here.
  const more = useMemo(() => {
    if (!words.length && boards.length) return [];
    const rank = (p: PlatformItem) => (p.id === 'arduino:avr' ? 0 : p.maintainer === 'Arduino' ? 1 : 2);
    return platforms.filter((p) => !p.installed && p.latest && !p.deprecated).sort((a, b) => rank(a) - rank(b))
      .flatMap((p) => p.boards.map((name) => ({ name, p }))).filter((b) => words.every((w) => `${b.name} ${b.p.id} ${b.p.name}`.toLowerCase().includes(w))).slice(0, 80);
  }, [platforms, q, boards.length]);
  const [far, setFar] = useState<CommunityPack[]>([]); useEffect(() => { if (words.length && !far.length) call('platforms.community').then(setFar, () => {}); }, [q]);
  const others = useMemo(() => (words.length && q.trim().length > 2 ? far.flatMap((p) => p.boards.map((name) => ({ name, p }))).filter((b) => words.every((w) => `${b.name} ${b.p.id} ${b.p.name}`.toLowerCase().includes(w))).slice(0, 40) : []), [far, q]);
  /** A package from somebody else's address: the user is told whose it is before anything is loaded. */
  const adopt = async (p: CommunityPack) => { if (!(await sure(`${p.name} (${p.by || p.id})\n${[p.url, ...(p.lists ?? [])].join('\n')}\n\n${p.c ? t('plainC') + '\n\n' : ''}${p.own ? t('ownWords') + '\n\n' : ''}${t('communityAsk')}`, t('communityYes'), false))) return; await saveSettings({ urls: [...new Set([...useStore.getState().settings!.urls, p.url, ...(p.lists ?? [])])] }); setFar((l) => l.filter((x) => x.url !== p.url)); await guard(() => call('engine.restart')); };
  const add = async (name: string, p: PlatformItem) => {
    if (installing) return;
    setInstalling(p.id);
    const ok = await guard(async () => { await call('platforms.install', p.id, p.latest); return true; });
    await afterPackagesChanged();
    setInstalling('');
    const all = useStore.getState().boards.filter((b) => b.fqbn.startsWith(p.id + ':')), hit = all.find((b) => b.name === name);
    if (ok && hit) await choose(hit.fqbn);
  };
  const job = installing ? progress['platform:' + installing] ?? { text: '', percent: 0 } : undefined;
  return (
    <div className="veil" onMouseDown={(e) => { if (e.target === e.currentTarget) close(); }}>
      <div className="picker" role="dialog" aria-label={t('selectBoard')}>
        <input autoFocus value={q} placeholder={t('findBoard')} onChange={(e) => setQ(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter' && list[0]) void choose(list[0].fqbn); }} />
        <div className="cols">
          <div className="scroll">
            {job && <div className="pad"><div className="prog"><i style={{ width: `${job.percent}%` }} /><span>{job.text || t('working')}</span></div>{driverHint() && <p className="dim hint">{driverHint()}</p>}</div>}
            {!boards.length && !job && <p className="pad dim">{t(engine.status === 'ready' ? 'noBoards' : 'loadingBoards')}</p>}
            {found.length > 0 && !q && <><div className="group">{t('detected')}</div>{found.map((b) => <button key={b.fqbn + b.port.address} className="brow" onClick={() => choose(b.fqbn, b.port.address)}><b>{b.name}</b><em>{b.port.address}</em></button>)}</>}
            {list.map((b) => <button key={b.fqbn} className={fqbn.startsWith(b.fqbn) ? 'brow on' : 'brow'} onClick={() => choose(b.fqbn)}><b>{b.name}</b><em>{b.platform}</em></button>)}
            {more.length > 0 && <><div className="group">{t('installable')}</div>{more.map((b) => <button key={b.p.id + b.name} className="brow add" disabled={!!installing} onClick={() => void add(b.name, b.p)}><b>{b.name}</b><em>{b.p.name} <i>{t('install')}</i></em></button>)}</>}
            {others.length > 0 && <><div className="group">{t('community')}</div>{others.map((b) => <button key={b.p.url + b.p.id + b.name} className="brow add" onClick={() => guard(() => adopt(b.p))}><b>{b.name}</b><em>{b.p.name} <i>{t('communityAdd')}</i></em></button>)}</>}
            {!!words.length && !list.length && !more.length && !others.length && <p className="pad dim">{t('noResults')}</p>}
          </div>
          <div className="scroll ports"><div className="group">{t('port')}</div>
            {!ports.length && <p className="pad dim">{t('noPort')}</p>}
            {ports.map((p) => <button key={p.protocol + p.address} className={p.address === port ? 'brow on' : 'brow'} onClick={() => void selectPort(p.address)}><b>{p.label}</b><em>{p.boards[0]?.name ?? p.protocolLabel}</em></button>)}</div>
        </div>
      </div>
    </div>
  );
}
