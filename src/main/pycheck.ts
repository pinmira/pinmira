// Worker thread: the compiler of MicroPython checks a file. Nothing of the file is run.
import { parentPort, workerData } from 'node:worker_threads';

const { folder } = workerData as { folder: string };
interface Python { globals: { set(n: string, v: unknown): void }; runPython(s: string): unknown }
const ready = (async () => { const m = await import(/* @vite-ignore */ folder + '/micropython.mjs') as { loadMicroPython(o: Record<string, unknown>): Promise<Python> }; return m.loadMicroPython({ url: decodeURIComponent(new URL(folder + '/micropython.wasm').pathname).replace(/^\/([A-Za-z]:)/, '$1'), stdout() {}, stderr() {} }); })();
ready.catch((e) => parentPort!.postMessage({ failed: String(e) }));
parentPort!.on('message', async (m: { id: number; name: string; text: string }) => {
  let error = '';
  try { const p = await ready; p.globals.set('_s', m.text); p.globals.set('_n', m.name); p.runPython('compile(_s,_n,"exec")\n'); } catch (e) { error = e instanceof Error ? e.message : String(e); }
  parentPort!.postMessage({ id: m.id, error });
});
