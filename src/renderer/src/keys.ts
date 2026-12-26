// The app's own shortcuts. They are caught before the editor sees them, so they work everywhere and
// can be changed in the settings.
import { openDialog, newSketch } from './Panels';
import { archive, build, call, closeTab, guard, nextTab, saveAll, saveAs, saveFile, splitView, upload, useStore, zoom, type Panel } from './store';
import type { Key } from './i18n';

/** The file whose text has the focus. */
const current = () => { const s = useStore.getState(), e = document.activeElement; return e?.closest('.second') ? s.second : e?.closest('.diff') ? s.diff?.path : s.active; };
const panel = (id: Panel) => () => useStore.setState((s) => ({ panel: s.panel === id ? null : id })), sim = async () => { const m = await import('./sim'); if (m.useSim.getState().state === 'off') await guard(() => m.startSim()); else m.stopSim(); };
export const COMMANDS: { id: string; label: Key; keys: string; run: () => unknown }[] = [
  { id: 'build', label: 'build', keys: 'Ctrl+R', run: () => build() }, { id: 'upload', label: 'upload', keys: 'Ctrl+U', run: upload }, { id: 'simulate', label: 'simulate', keys: 'Ctrl+Shift+R', run: sim },
  { id: 'save', label: 'saveIt', keys: 'Ctrl+S', run: () => { const p = current(); return p && saveFile(p); } }, { id: 'saveAll', label: 'saveAllFiles', keys: 'Ctrl+Alt+S', run: saveAll }, { id: 'saveAs', label: 'saveAs', keys: 'Ctrl+Shift+S', run: saveAs }, { id: 'archive', label: 'archive', keys: '', run: archive },
  { id: 'open', label: 'openFolder', keys: 'Ctrl+O', run: openDialog }, { id: 'new', label: 'newSketch', keys: 'Ctrl+N', run: newSketch }, { id: 'window', label: 'newWindow', keys: 'Ctrl+Shift+N', run: () => guard(() => call('window.new')) },
  { id: 'close', label: 'closeTab', keys: 'Ctrl+W', run: () => { const p = useStore.getState().active; return p && closeTab(p); } }, { id: 'next', label: 'nextTab', keys: 'Ctrl+Tab', run: () => nextTab(1) }, { id: 'previous', label: 'previousTab', keys: 'Ctrl+Shift+Tab', run: () => nextTab(-1) }, { id: 'split', label: 'split', keys: '', run: splitView },
  { id: 'side', label: 'sidePanel', keys: 'Ctrl+B', run: () => useStore.setState((s) => ({ panel: s.panel ? null : 'files' })) }, { id: 'bottom', label: 'bottomPanel', keys: 'Ctrl+J', run: () => useStore.setState((s) => ({ bottom: s.bottom ? null : 'output' })) }, { id: 'monitor', label: 'monitor', keys: 'Ctrl+Shift+M', run: () => useStore.setState({ bottom: 'monitor' }) }, { id: 'plotter', label: 'plotter', keys: 'Ctrl+Shift+L', run: () => useStore.setState({ bottom: 'plotter' }) },
  { id: 'board', label: 'selectBoard', keys: 'Ctrl+Shift+B', run: () => useStore.setState({ picker: true }) }, { id: 'search', label: 'search', keys: 'Ctrl+Shift+H', run: panel('search') }, { id: 'examples', label: 'examples', keys: 'Ctrl+Shift+E', run: panel('examples') }, { id: 'git', label: 'git', keys: 'Ctrl+Shift+G', run: panel('git') },
  { id: 'bigger', label: 'bigger', keys: 'Ctrl++', run: () => zoom(1) }, { id: 'smaller', label: 'smaller', keys: 'Ctrl+-', run: () => zoom(-1) }, { id: 'autoSize', label: 'autoSize', keys: 'Ctrl+0', run: () => zoom(0) }, { id: 'explain', label: 'refExplain', keys: 'Ctrl+F1', run: async () => (await import('./reference')).explain() }, { id: 'guide', label: 'guide', keys: 'F1', run: () => guard(() => call('app.guide')) },
];
const NAMES: Record<string, string> = { ' ': 'Space', '=': '+', escape: 'Esc', arrowup: 'Up', arrowdown: 'Down', arrowleft: 'Left', arrowright: 'Right', delete: 'Del' };
/** "Ctrl+Shift+M" for a key press; empty while only Ctrl, Shift or Alt is down. */
export function combo(e: { key: string; ctrlKey: boolean; metaKey: boolean; altKey: boolean; shiftKey: boolean }): string {
  const k = e.key.toLowerCase();
  if (/^(control|shift|alt|altgraph|meta|dead|process|unidentified|)$/.test(k)) return '';
  const name = NAMES[k] ?? (k.length === 1 ? k.toUpperCase() : k[0].toUpperCase() + k.slice(1)), plain = /^[^A-Z0-9]$/.test(name) && !/^\p{L}$/u.test(name); // Shift is part of a sign such as +.
  return [...(e.ctrlKey || e.metaKey ? ['Ctrl'] : []), ...(e.altKey ? ['Alt'] : []), ...(e.shiftKey && !plain ? ['Shift'] : []), name].join('+');
}
/** A shortcut must not take away a letter: it needs Ctrl or Alt, or is a function key. */
export const usable = (keys: string) => /^(Ctrl|Alt)\+/.test(keys) || /^(Shift\+)?F\d{1,2}$/.test(keys);
export const keysOf = (id: string) => useStore.getState().settings?.keys?.[id] ?? COMMANDS.find((c) => c.id === id)!.keys;
export function listen(): () => void {
  const f = (e: KeyboardEvent) => {
    if (e.isComposing || (e.target as HTMLElement).closest?.('[data-record], .veil')) return;
    const keys = combo(e), c = keys && COMMANDS.find((x) => keysOf(x.id) === keys);
    if (!c || (keys === 'F1' && (e.target as HTMLElement).closest?.('.monaco-editor'))) return; // In the editor F1 is the list of its commands.
    e.preventDefault(); e.stopPropagation(); void c.run();
  };
  window.addEventListener('keydown', f, true);
  return () => window.removeEventListener('keydown', f, true);
}
