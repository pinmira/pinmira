import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, expect, it } from 'vitest';
import { FolderProvider, plan, Sync } from '../src/main/cloud';
import { parseVersions, wifiVersions } from '../src/main/wifi';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-sync-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const w = (d: string, f: string, t: string) => { fs.mkdirSync(path.dirname(path.join(d, f)), { recursive: true }); fs.writeFileSync(path.join(d, f), t); }, r = (d: string, f: string) => (fs.existsSync(path.join(d, f)) ? fs.readFileSync(path.join(d, f), 'utf8') : undefined);
it('decides by comparing both sides with the last common state', () => {
  const m = (o: Record<string, string>) => new Map(Object.entries(o)), p = (h: Record<string, string>, t: Record<string, string>, b = {}) => Object.fromEntries(plan(m(h), m(t), b).map((x) => [x.path, x.change]));
  expect(p({ a: '1', b: '1' }, { b: '1', c: '1' })).toEqual({ a: 'send', c: 'receive' });
  expect(p({ a: '2', b: '1', d: '1', e: '2' }, { a: '1', b: '2', c: '1', e: '3' }, { a: '1', b: '1', c: '1', d: '1', e: '1' })).toEqual({ a: 'send', b: 'receive', c: 'removeThere', d: 'removeHere', e: 'conflict' });
  expect(p({ a: '1' }, { a: '2' })).toEqual({ a: 'conflict' }); expect(p({}, { a: '2' }, { a: '1' })).toEqual({ a: 'conflict' });
});
it('two computers end up with the same project and lose nothing', async () => {
  const cloud = path.join(tmp, 'bulut'), one = path.join(tmp, 'pc1', 'Işık'), two = path.join(tmp, 'pc2', 'Işık'), bin: string[] = []; for (const d of [cloud, one, two]) fs.mkdirSync(d, { recursive: true });
  const a = new Sync(new FolderProvider(cloud), path.join(tmp, 's1')), b = new Sync(new FolderProvider(cloud), path.join(tmp, 's2')), trash = async (f: string) => { bin.push(path.basename(f)); fs.rmSync(f); };
  w(one, 'Işık.ino', 'v1'); w(one, 'src/şema.h', 'x'); w(one, 'build/a.hex', 'no'); w(one, '.git/config', 'no');
  expect(await a.run(one, {}, trash)).toEqual({ done: 2, left: [] }); expect(fs.existsSync(path.join(cloud, 'Işık', 'build'))).toBe(false); expect(fs.existsSync(path.join(cloud, 'Işık', '.git'))).toBe(false);
  expect((await b.run(two, {}, trash)).done).toBe(2); expect([r(two, 'Işık.ino'), r(two, 'src/şema.h')]).toEqual(['v1', 'x']); expect(await b.preview(two)).toEqual([]);
  w(two, 'Işık.ino', 'v2'); fs.rmSync(path.join(two, 'src/şema.h')); w(two, 'yeni.h', 'n'); await b.run(two, {}, trash);
  await a.run(one, {}, trash); expect([r(one, 'Işık.ino'), r(one, 'src/şema.h'), r(one, 'yeni.h')]).toEqual(['v2', undefined, 'n']); expect(bin).toEqual(['şema.h']);
  // Both change the same file: nobody is overwritten until somebody decides.
  w(one, 'Işık.ino', 'bir'); w(two, 'Işık.ino', 'iki'); await a.run(one, {}, trash); expect(await b.run(two, {}, trash)).toEqual({ done: 0, left: ['Işık.ino'] }); expect([r(two, 'Işık.ino'), r(path.join(cloud, 'Işık'), 'Işık.ino')]).toEqual(['iki', 'bir']);
  await b.run(two, { 'Işık.ino': 'mine' }, trash); await a.run(one, {}, trash); expect(r(one, 'Işık.ino')).toBe('iki');
  w(one, 'Işık.ino', 'p'); w(two, 'Işık.ino', 'q'); await a.run(one, {}, trash); await b.run(two, { 'Işık.ino': 'theirs' }, trash); expect(r(two, 'Işık.ino')).toBe('p');
});
it('a missing drive never looks like an empty project, and names cannot leave the folder', async () => {
  const d = path.join(tmp, 'pc3', 'P'); w(d, 'P.ino', 'x'); const s = new Sync(new FolderProvider(path.join(tmp, 'yok')), path.join(tmp, 's3'));
  await expect(s.run(d, {}, async () => {})).rejects.toThrow('SYNC_PLACE'); expect(r(d, 'P.ino')).toBe('x');
  await expect(new FolderProvider(tmp).write('P', '../../x', Buffer.from(''))).rejects.toThrow('SYNC_PATH');
});
it('reads the firmware list', () => { expect(parseVersions('[{"module":"NINA","firmware_version":"1.0.0","Latest":false},{"module":"NINA","firmware_version":"1.5.0","Latest":true}]')).toEqual([{ module: 'NINA', version: '1.5.0', latest: true }, { module: 'NINA', version: '1.0.0', latest: false }]); });
it.skipIf(!process.env.PINMIRA_ONLINE)('downloads and starts the tool for WiFi modules', async () => { const l = await wifiVersions(tmp, (u, i) => fetch(u, i), 'arduino:samd:nano_33_iot'); expect(l.some((x) => x.latest && x.module === 'NINA')).toBe(true); }, 120000);
