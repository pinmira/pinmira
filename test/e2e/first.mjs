// On a busy machine the app under test goes first. Does nothing unless FIRST=1.
import { execFileSync } from 'node:child_process';
import os from 'node:os';
export function goFirst(app) {
  if (!process.env.FIRST) return; const root = app.process().pid;
  const set = () => { try { os.setPriority(root, os.constants.priority.PRIORITY_HIGH); if (process.platform === 'win32') { const all = JSON.parse(execFileSync('powershell', ['-NoProfile', '-Command', "Get-CimInstance Win32_Process -Filter \"Name='electron.exe' or Name='arduino-cli.exe' or Name='clangd.exe'\" | Select-Object ProcessId,ParentProcessId | ConvertTo-Json -Compress"], { encoding: 'utf8' })), mine = new Set([root]); for (let i = 0; i < 3; i++) for (const p of [all].flat()) if (mine.has(p.ParentProcessId)) mine.add(p.ProcessId); for (const p of mine) try { os.setPriority(p, os.constants.priority.PRIORITY_HIGH); } catch { /* Gone already. */ } } } catch { /* Only slower. */ } };
  set(); const id = setInterval(set, 15000); id.unref(); app.on('close', () => clearInterval(id));
}
/** The page behaves as if its window were in front, whatever the person at the computer is doing. */
export async function focused(w) { const c = await w.context().newCDPSession(w); await c.send('Emulation.setFocusEmulationEnabled', { enabled: true }); }
