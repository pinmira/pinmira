// Reads a chip through a debug probe with OpenOCD. The flash of an ARM Cortex-M chip lies in its memory, so
// it can be copied without knowing the exact chip. Writing needs the flash driver of the chip family.
import crypto from 'node:crypto';
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { Route } from '../shared/chips';

type Log = (t: string, e: boolean) => void;
type Runner = (exe: string, args: string[], log: Log, cwd?: string) => Promise<void>;
export const NO_PROBE = /open failed|unable to open|no device found|unable to find a matching|No J-Link device|XDS110: failed to connect|unable to find CMSIS-DAP|no cmsis-dap|Ready for Remote Connections\s*$/i;
const ADAPTERS = ['cmsis-dap', 'stlink', 'jlink', 'xds110', 'ti-icdi'], QUIET = ['gdb_port disabled', 'tcl_port disabled', 'telnet_port disabled'], q = (f: string) => `{${f.replace(/\\/g, '/')}}`;
const files = (dir: string) => fs.readdirSync(dir).filter((f) => /^part\d+\.bin$/.test(f)).sort();

/** The amount that is read: what the package names, up to the next power of two, since bootloader and settings lie there, too. */
export const span = (known: number) => { let n = 16384; while (n < known) n *= 2; return known ? Math.min(n, 16 << 20) : 1 << 20; };
/** Where STM32 chips name the size of their flash in KB (FLASHSIZE_BASE in the headers of ST). Families with more than one address are left out. */
const SIZE_AT: Record<string, string> = { stm32c0x: '0x1FFF75A0', stm32f0x: '0x1FFFF7CC', stm32f1x: '0x1FFFF7E0', stm32f2x: '0x1FFF7A22', stm32f3x: '0x1FFFF7CC', stm32f4x: '0x1FFF7A22', stm32g0x: '0x1FFF75E0', stm32g4x: '0x1FFF75E0', stm32l0: '0x1FF8007C', stm32l4x: '0x1FFF75E0', stm32u5x: '0x0BFA07A0', stm32wbx: '0x1FFF75E0' };
export function script(o: { route: Route; adapter?: string; scripts?: string[]; what: 'read' | 'write'; file: string; known: number }): string {
  const { route: r } = o, chip = r.target && r.core !== 'arm' ? [`source [find target/${r.target}.cfg]`] : o.what === 'write' ? [`source [find target/${r.target}.cfg]`] : ['source [find target/swj-dp.tcl]', 'swj_newdap chip cpu -irlen 4', 'dap create chip.dap -chain-position chip.cpu', 'target create chip.cpu cortex_m -dap chip.dap'];
  const head = o.scripts?.length ? o.scripts.map((s) => `source [find ${q(s)}]`) : [`source [find interface/${o.adapter}.cfg]`, ...(r.core === 'arm' ? ['catch {transport select swd}'] : []), ...chip, ...(r.core === 'stm8' ? [] : ['adapter speed 1000'])];
  const base = r.ask && o.what === 'read' ? '$base' : '0x' + r.base.toString(16), all = span(o.known), step = all > 262144 ? 16384 : 1024;
  // A read beyond the end of the flash fails; what came before is the whole chip.
  // Register VTOR holds the address of the running program's vectors; its top byte is the memory it lies in. RAM does not count.
  const ask = r.ask ? ['set base 0', 'catch { set v [lindex [read_memory 0xE000ED08 32 1] 0]; set hi [expr {$v >> 24}]; if {$hi < 0x20 || ($hi >= 0x60 && $hi < 0xa0)} { set base [expr {$hi << 24}] } }', 'echo "flash at $base"'] : [];
  // The board that was picked may name less than the chip holds: many "64 KB" chips have 128. Twice the size is tried; the end of the flash ends the copy.
  const more = r.core === 'arm' && r.base === 0x08000000, at = SIZE_AT[r.target ?? ''];
  const size = [`set top ${all}`, ...(more && at ? [`catch { set kb [expr {[lindex [read_memory ${at} 16 1] 0] + 0}]; if {$kb >= 8 && $kb <= 8192} { echo "flash size $kb KB"; if {$kb * 1024 > $top} { set top [expr {$kb * 1024}] } } }`] : []), ...(more ? ['set top [expr {$top * 2}]'] : [])];
  const read = ['halt', ...ask, ...size, `for {set i 0} {$i * ${step} < $top} {incr i} { if {[catch {dump_image [format "part%05d.bin" $i] [expr {${base} + $i * ${step}}] ${step}}]} break }`, 'resume'];
  const write = ['reset halt', `flash write_image erase ${q(o.file)} ${base} bin`, `verify_image ${q(o.file)} ${base} bin`, 'reset run'];
  return [...QUIET, ...head, 'init', ...(o.what === 'read' ? read : write), 'shutdown', ''].join('\n');
}
export interface Probe { exe: string; dir?: string; /** Files of the board package that name probe and chip. */ scripts?: string[]; route: Route; known: number; run: Runner }
export async function probe(o: Probe, what: 'read' | 'write', file: string, log: Log, cwd: string): Promise<void> {
  if (what === 'write' && !o.scripts?.length && !o.route.target) throw new Error('PROBE_NO_WRITE');
  // The tool of a package is used with the files of that package only; it is often too old for the general way.
  const ways: { adapter?: string; scripts?: string[] }[] = o.scripts?.length ? [{ scripts: o.scripts }] : ADAPTERS.map((adapter) => ({ adapter }));
  // Some packages leave a gap where the chosen programmer would be named.
  const missing = o.scripts?.filter((x) => !x || /[\\/]\.cfg$/.test(x)) ?? [];
  for (const w of missing.length ? ways.filter((x) => !x.scripts) : ways) {
    const f = path.join(cwd, 'probe.cfg'); fs.writeFileSync(f, script({ ...o, ...w, what, file })); for (const x of files(cwd)) fs.rmSync(path.join(cwd, x));
    let said = '';
    try { await o.run(o.exe, [...(o.dir ? ['-s', o.dir] : []), '-f', f], (t) => { said += t; }, cwd); } catch (e) {
      if (NO_PROBE.test(said) || (w.scripts && /can't find|couldn't (read|open)|in procedure 'script'/i.test(said))) continue; // Not this kind of probe, or files that do not work without a chosen programmer.
      log(said, true); throw /init mode failed|cannot read idr|no target|connect_assert|unable to connect to the target|examination failed/i.test(said) ? new Error('PROBE_NO_CHIP') : e;
    }
    log(said, false); if (what === 'write') return;
    const parts = files(cwd).map((x) => path.join(cwd, x)).filter((x) => fs.statSync(x).size); if (!parts.length) throw new Error('READ_PROTECTED');
    const d = Buffer.concat(parts.map((x) => fs.readFileSync(x))), chip = Number(/flash size (\d+) KB/.exec(said)?.[1] ?? 0) * 1024;
    if (d.length < chip) throw new Error('STM32_SILENT'); // The connection broke off: half a copy is no backup.
    // Empty memory beyond the size that is known is left out, so the copy fits back into the same chip.
    let end = d.length; const least = Math.max(chip, span(o.known)); while (end > least && d[end - 1] === 0xff) end--;
    fs.writeFileSync(file, d.subarray(0, end)); return;
  }
  throw new Error('PROBE_MISSING');
}

// OpenOCD (GPL-2.0) of the xPack project, taken from an installed board package or downloaded when first needed.
const VERSION = '0.12.0-6';
export const FILES: Record<string, [string, string]> = {
  'win32-x64': ['https://github.com/xpack-dev-tools/openocd-xpack/releases/download/v0.12.0-6/xpack-openocd-0.12.0-6-win32-x64.zip', 'c57724f87219bafde78f61b54fb7f303f456fed9826a3d0ee2d54d461ad58020'],
  'linux-x64': ['https://github.com/xpack-dev-tools/openocd-xpack/releases/download/v0.12.0-6/xpack-openocd-0.12.0-6-linux-x64.tar.gz', '7e762af5f9a4f21ac03130ddce36acf996f3e67c4ee1526ed3d4f8ad89e65c77'],
  'linux-arm64': ['https://github.com/xpack-dev-tools/openocd-xpack/releases/download/v0.12.0-6/xpack-openocd-0.12.0-6-linux-arm64.tar.gz', '46cca363793d35b65d815c0b9ddff765a082cfdf226868390eef69132368aa3d'],
  'darwin-x64': ['https://github.com/xpack-dev-tools/openocd-xpack/releases/download/v0.12.0-6/xpack-openocd-0.12.0-6-darwin-x64.tar.gz', 'aa5052790b003f18e64691a3b8b7a650d4ce54f72fbbb23f1aed2d26a5795b76'],
  'darwin-arm64': ['https://github.com/xpack-dev-tools/openocd-xpack/releases/download/v0.12.0-6/xpack-openocd-0.12.0-6-darwin-arm64.tar.gz', '4f458dea82af3529d4dc71544abfd8c8c96ebe6c521868f87c6697b0866c9e99'],
};
export async function openocd(packages: string, dir: string, get: (url: string, init: { signal: AbortSignal }) => Promise<Response>): Promise<{ exe: string; dir: string }> {
  const name = process.platform === 'win32' ? 'openocd.exe' : 'openocd', at = (d: string) => ({ exe: path.join(d, 'bin', name), dir: path.join(d, 'openocd', 'scripts') }), ok = (x: { exe: string; dir: string }) => fs.existsSync(x.exe) && fs.existsSync(path.join(x.dir, 'interface'));
  const own = path.join(packages, 'STMicroelectronics', 'tools', 'xpack-openocd'), to = path.join(dir, `openocd-${VERSION}`);
  for (const d of [...(fs.existsSync(own) ? fs.readdirSync(own).sort().reverse().map((v) => path.join(own, v)) : []), to]) if (ok(at(d))) return at(d);
  const f = FILES[`${process.platform}-${process.arch}`]; if (!f) throw new Error('PROBE_TOOL');
  const r = await get(f[0], { signal: AbortSignal.timeout(300000) }).catch(() => undefined); if (!r?.ok) throw new Error('PROBE_TOOL');
  const data = Buffer.from(await r.arrayBuffer()); if (crypto.createHash('sha256').update(data).digest('hex') !== f[1]) throw new Error('PROBE_TOOL');
  const tmp = to + '.part', pack = path.join(tmp, 'pack'), tar = process.platform === 'win32' ? path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32', 'tar.exe') : 'tar';
  fs.rmSync(tmp, { recursive: true, force: true }); fs.mkdirSync(tmp, { recursive: true }); fs.writeFileSync(pack, data);
  // Two files with Cyrillic names cannot be unpacked by the tar of Windows; they are for chips nobody asks for here.
  const only = (err: string) => /\S/.test(err) && err.split(/\r?\n/).every((l) => !l.trim() || /unreadable filename|delayed from previous errors/.test(l));
  await new Promise<void>((done, fail) => execFile(tar, ['-xf', pack, '-C', tmp], { windowsHide: true }, (e, _out, err) => (e && !only(err) ? fail(new Error('PROBE_TOOL')) : done())));
  fs.rmSync(pack); const inner = fs.readdirSync(tmp); fs.renameSync(inner.length === 1 ? path.join(tmp, inner[0]) : tmp, to); fs.rmSync(tmp, { recursive: true, force: true }); if (!ok(at(to))) throw new Error('PROBE_TOOL');
  return at(to);
}
