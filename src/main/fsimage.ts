// Packs the project's "data" folder into a LittleFS image and writes it to the board's file
// system area, for ESP8266, ESP32 and RP2040. Tools and addresses come from the board package.
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

export interface FsPlan { tool: string; start: number; size: number; block: number; page: number; upload: (image: string, port: string) => { exe: string; args: string[] } }
type Props = Record<string, string>;
const exeIn = (dir: string | undefined, ...names: string[]) => (dir ? names.flatMap((n) => [path.join(dir, n + '.exe'), path.join(dir, n)]).find((f) => fs.existsSync(f) && fs.statSync(f).isFile()) : undefined);

/** First LittleFS/SPIFFS row of an ESP32 partition table: name, type, subtype, offset, size. */
export function fsPartition(csv: string): { start: number; size: number } | undefined {
  const number = (s: string) => { const m = /^(0x[0-9a-f]+|\d+)\s*([km]?)$/i.exec(s.trim()); return m ? Number(m[1]) * (/k/i.test(m[2]) ? 1024 : /m/i.test(m[2]) ? 1048576 : 1) : NaN; };
  for (const l of csv.split(/\r?\n/)) {
    const c = l.replace(/#.*/, '').split(',').map((x) => x.trim());
    if (c[1] === 'data' && /^(spiffs|littlefs)$/i.test(c[2] ?? '')) { const start = number(c[3]), size = number(c[4]); if (start && size) return { start, size }; }
  }
  return undefined;
}

export function planFs(p: Props, buildPath: string): FsPlan {
  const need = <T>(x: T | undefined): T => { if (x === undefined) throw new Error('FS_TOOL_MISSING'); return x; };
  const python = () => need(exeIn(p['runtime.tools.python3.path'] ?? p['runtime.tools.pqt-python3.path'], 'python3', 'bin/python3'));
  const scripts = path.join(p['runtime.platform.path'] ?? '', 'tools'), hex = (n: number) => '0x' + n.toString(16);
  if (p['build.spiffs_start'] !== undefined) { // ESP8266
    const start = Number(p['build.spiffs_start']), end = Number(p['build.spiffs_end']);
    if (!(end > start)) throw new Error('FS_NO_SPACE');
    return {
      tool: need(exeIn(p['runtime.tools.mklittlefs.path'], 'mklittlefs')), start, size: end - start, block: Number(p['build.spiffs_blocksize']) || 8192, page: Number(p['build.spiffs_pagesize']) || 256,
      upload: (image, port) => ({ exe: python(), args: ['-I', path.join(scripts, 'upload.py'), '--chip', 'esp8266', '--port', port, '--baud', p['upload.speed'] ?? '115200', 'write_flash', hex(start), image] }),
    };
  }
  if (p['build.fs_start'] !== undefined) { // RP2040 and RP2350
    const start = Number(p['build.fs_start']), size = Number(p['build.fs_end']) - start;
    if (!(size > 0)) throw new Error('FS_NO_SPACE');
    return {
      tool: need(exeIn(p['runtime.tools.pqt-mklittlefs.path'], 'mklittlefs')), start, size, block: 4096, page: 256,
      upload: (image, port) => ({ exe: python(), args: ['-I', path.join(scripts, 'uf2conv.py'), '--base', hex(start), ...(port ? ['--serial', port] : []), '--family', /rp2350/i.test(p['build.chip'] ?? '') ? 'RP2350' : 'RP2040', image] }),
    };
  }
  const table = path.join(buildPath, 'partitions.csv');
  if (/^esp32/.test(p['build.mcu'] ?? '') && fs.existsSync(table)) {
    const area = fsPartition(fs.readFileSync(table, 'utf8'));
    if (!area) throw new Error('FS_NO_SPACE');
    // esptool 5 changed the spelling of its commands.
    const write = Object.entries(p).some(([k, v]) => k.startsWith('tools.esptool_py.') && v.includes('write-flash')) ? 'write-flash' : 'write_flash';
    return {
      tool: need(exeIn(p['runtime.tools.mklittlefs.path'], 'mklittlefs')), ...area, block: 4096, page: 256,
      upload: (image, port) => ({ exe: need(exeIn(p['runtime.tools.esptool_py.path'], 'esptool')), args: ['--chip', p['build.mcu'], '--port', port, '--baud', p['upload.speed'] ?? '460800', write, hex(area.start), image] }),
    };
  }
  throw new Error('FS_UNSUPPORTED');
}

export function run(exe: string, args: string[], log: (text: string, error: boolean) => void, cwd?: string): Promise<void> {
  return new Promise((ok, fail) => {
    const p = spawn(exe, args, { windowsHide: true, cwd });
    let last = '';
    const read = (error: boolean) => (d: Buffer) => { last = (last + d).slice(-600); log(String(d), error); };
    p.stdout.on('data', read(false)); p.stderr.on('data', read(true));
    p.once('error', fail);
    p.once('close', (code) => (code ? fail(new Error(last.trim().split(/\r?\n/).slice(-3).join('\n') || `Exit code ${code}`)) : ok()));
  });
}
/** Returns the image file. Fails when the files do not fit. */
export async function buildFs(sketch: string, plan: FsPlan, buildPath: string, log: (text: string, error: boolean) => void): Promise<string> {
  const data = path.join(sketch, 'data');
  if (!fs.existsSync(data) || !fs.readdirSync(data).length) throw new Error('FS_NO_DATA');
  // On Windows the tool stores names in the system code page, so a sketch would not find such a file by its UTF-8 name.
  const odd = fs.readdirSync(data, { recursive: true, encoding: 'utf8' }).find((f) => /[^\x20-\x7e]/.test(f));
  if (odd) throw new Error(`FS_NAME ${odd}`);
  // The image tool cannot read paths with non-ASCII letters on Windows.
  const copy = path.join(buildPath, 'data'), image = path.join(buildPath, 'littlefs.bin');
  fs.rmSync(copy, { recursive: true, force: true }); fs.cpSync(data, copy, { recursive: true });
  const area = ['-p', String(plan.page), '-b', String(plan.block), '-s', String(plan.size), image];
  await run(plan.tool, ['-c', copy, ...area], log);
  // The tool reports success even if a file in a subfolder did not fit, so the image is read back.
  let list = '';
  await run(plan.tool, ['-l', ...area], (text) => { list += text; });
  const packed = new Map([...list.matchAll(/^(\d+)\t(\/[^\t\r\n]+)/gm)].map((m) => [m[2], Number(m[1])]));
  for (const f of fs.readdirSync(copy, { recursive: true, encoding: 'utf8' })) {
    const s = fs.statSync(path.join(copy, f)), name = '/' + f.replace(/\\/g, '/');
    if (s.isFile() && !/(^|\/)(\.DS_Store|\.git)(\/|$)/.test(name) && packed.get(name) !== s.size) throw new Error(`FS_FULL ${name}`);
  }
  return image;
}
