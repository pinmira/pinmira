// Firmware and root certificates of the wireless modules on some Arduino boards. Arduino's own tool
// for this (AGPL-3.0) is downloaded the first time it is needed and checked against its published checksum.
import { execFile, spawn } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const VERSION = '2.4.1', FILES: Record<string, [string, string]> = {
  'win32-x64': ['Windows_64bit.zip', '6fc728f8b9edb42eaf80e375abd07624396dbe218d91364116a761ae733fee59'], 'linux-x64': ['Linux_64bit.tar.gz', 'a21ea7596d0b883b24fc09bcfc3000f3a77b195004eb508f9a2deb70003f538e'], 'linux-arm64': ['Linux_ARM64.tar.gz', '00412715a4d1dca4b2a524bfd9f856bc0aafbdd1d14c8b805543fcf9d632ca18'],
  'darwin-x64': ['macOS_64bit.tar.gz', '28b8a57ec94277b8145e3d99bbc703f44a4c3d1ae7c1219aa97ef04306510891'], 'darwin-arm64': ['macOS_ARM64.tar.gz', '82f45d960b1d0d61300232e47c394c865237c8d70a9bf85285de4a9e0ce25e72'],
};
export interface WifiFirmware { module: string; version: string; latest: boolean }
type Get = (url: string, init: { signal: AbortSignal }) => Promise<Response>;

async function tool(dir: string, get: Get): Promise<string> {
  const exe = path.join(dir, `fwuploader-${VERSION}`, process.platform === 'win32' ? 'arduino-fwuploader.exe' : 'arduino-fwuploader');
  if (fs.existsSync(exe)) return exe;
  const f = FILES[`${process.platform}-${process.arch}`];
  if (!f) throw new Error('WIFI_TOOL');
  const r = await get(`https://github.com/arduino/arduino-fwuploader/releases/download/${VERSION}/arduino-fwuploader_${VERSION}_${f[0]}`, { signal: AbortSignal.timeout(300000) }).catch(() => undefined);
  if (!r?.ok) throw new Error('WIFI_TOOL');
  const data = Buffer.from(await r.arrayBuffer());
  if (crypto.createHash('sha256').update(data).digest('hex') !== f[1]) throw new Error('WIFI_TOOL');
  const to = path.dirname(exe), tmp = to + '.part', pack = path.join(tmp, 'pack');
  fs.rmSync(tmp, { recursive: true, force: true }); fs.mkdirSync(tmp, { recursive: true }); fs.writeFileSync(pack, data);
  const tar = process.platform === 'win32' ? path.join(process.env.SystemRoot ?? 'C:\\Windows', 'System32', 'tar.exe') : 'tar';
  await new Promise<void>((ok, fail) => execFile(tar, ['-xf', pack, '-C', tmp], { windowsHide: true }, (e) => (e ? fail(new Error('WIFI_TOOL')) : ok())));
  fs.rmSync(pack); fs.renameSync(tmp, to);
  return exe;
}
export async function wifiVersions(dir: string, get: Get, fqbn: string): Promise<WifiFirmware[]> {
  const exe = await tool(dir, get), board = fqbn.split(':').slice(0, 3).join(':');
  const out = await new Promise<string>((ok, fail) => execFile(exe, ['firmware', 'list', '-b', board, '--format', 'json'], { windowsHide: true, maxBuffer: 1e7 }, (e, o, err) => (e ? fail(new Error((err || e.message).trim())) : ok(o))));
  return parseVersions(out);
}
export const parseVersions = (json: string): WifiFirmware[] => (JSON.parse(json) as { module: string; firmware_version: string; Latest: boolean }[]).map((x) => ({ module: x.module, version: x.firmware_version, latest: x.Latest })).reverse();
/** Writes a firmware, or the root certificates of the given hosts. */
export async function wifiWrite(dir: string, get: Get, a: { fqbn: string; port: string; firmware?: string; hosts?: string[] }, log: (text: string, error: boolean) => void): Promise<void> {
  const hosts = (a.hosts ?? []).map((h) => h.trim().replace(/^https?:\/\//, '').replace(/\/.*$/, '')).filter(Boolean);
  if ((!a.firmware && !hosts.length) || hosts.some((h) => !/^[a-z0-9.-]+(:\d+)?$/i.test(h))) throw new Error('WIFI_HOST');
  const exe = await tool(dir, get);
  const args = [...(a.firmware ? ['firmware', 'flash', '-m', a.firmware] : ['certificates', 'flash', ...hosts.flatMap((h) => ['-u', /:\d+$/.test(h) ? h : h + ':443'])]), '-b', a.fqbn.split(':').slice(0, 3).join(':'), '-a', a.port];
  await new Promise<void>((ok, fail) => { const p = spawn(exe, args, { windowsHide: true }); let last = ''; p.stdout.on('data', (d) => log(String(d), false)); p.stderr.on('data', (d) => { last = (last + d).slice(-500); log(String(d), true); }); p.once('error', fail); p.once('close', (c) => (c ? fail(new Error(last.trim().split(/\r?\n/).at(-1) || `Exit code ${c}`)) : ok())); });
}
