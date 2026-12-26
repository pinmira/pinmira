import { contextBridge, ipcRenderer, webUtils } from 'electron';

ipcRenderer.setMaxListeners(100); // One listener per subscription.
// The UI only gets two functions; the main process validates every channel name.
contextBridge.exposeInMainWorld('ide', {
  call: async (name: string, ...args: unknown[]) => {
    const r = await ipcRenderer.invoke('call', name, args);
    if (r.error !== undefined) throw new Error(r.error);
    return r.value;
  },
  on: (name: string, cb: (payload: unknown) => void) => {
    const f = (_e: unknown, n: string, payload: unknown) => { if (n === name) cb(payload); };
    ipcRenderer.on('event', f);
    return () => { ipcRenderer.removeListener('event', f); };
  },
});

// A folder or .ino file dropped on the window opens as a project. Without this the page would be replaced by the file.
window.addEventListener('dragover', (e) => { if (e.dataTransfer?.types.includes('Files')) { e.preventDefault(); e.dataTransfer.dropEffect = 'copy'; } });
window.addEventListener('drop', (e) => {
  const f = e.dataTransfer?.files[0];
  if (!f) return;
  e.preventDefault(); e.stopPropagation();
  window.dispatchEvent(new CustomEvent('pinmira-drop', { detail: webUtils.getPathForFile(f) }));
}, true);
