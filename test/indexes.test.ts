import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { download, mendList, onDisk } from '../src/main/indexes';

describe('package lists', () => {
  it('mends small faults and leaves good lists as they are', () => {
    const good = '{ "packages": [ {"name":"a","platforms":[],"tools":[]} ] }'; expect(mendList(good)).toBe(good); expect(() => mendList('{"packages":{}}')).toThrow();
    const r = JSON.parse(mendList(JSON.stringify({ packages: [{ name: 'a', platforms: [{ boards: { name: 'B' } }], tools: { name: 'gcc', systems: [{ url: 'https://x/a' }, { url: 'https://x/b', checksum: 'SHA-256:1' }, { url: 'https://x/c' }] } }] }), { 'https://x/a': ['ff', 5], 'https://x/b': ['ee', 6] })) as { packages: { platforms: object[]; tools: { systems: object[] }[] }[] }; expect(r.packages[0].platforms).toEqual([{ boards: [{ name: 'B' }] }]);
    expect(r.packages[0].tools[0].systems).toEqual([{ url: 'https://x/a', checksum: 'SHA-256:ff', size: '5' }, { url: 'https://x/b', checksum: 'SHA-256:1' }, { url: 'https://x/c' }]);
    expect(JSON.parse(mendList(JSON.stringify({ packages: [{ name: 'My Boards 5.0', platforms: [{ toolsDependencies: [{ packager: 'My Boards 5.0', name: 'gcc' }] }] }] })))).toEqual({ packages: [{ name: 'My_Boards_5.0', platforms: [{ toolsDependencies: [{ packager: 'My_Boards_5.0', name: 'gcc' }] }] }] });
  });
  let dir = '';
  beforeEach(() => { dir = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-')); });
  afterEach(() => fs.rmSync(dir, { recursive: true, force: true }));
  const urls = ['https://a.example/package_a_index.json', 'https://b.example/x/package_b_index.json', 'https://c.example/package_c_index.json', 'https://d.example/package_d_index.json'];
  const get = async (url: string, { signal }: { signal: AbortSignal }) => {
    if (url.includes('b.example')) return new Promise<never>((_ok, fail) => signal.addEventListener('abort', () => fail(new Error('timeout'))));
    return { ok: !url.includes('c.example'), status: 404, text: async () => (url.includes('d.example') ? '<html>login</html>' : '{"packages":[]}') };
  };
  it('keeps what works when others hang, fail or answer with a web page', async () => {
    fs.writeFileSync(path.join(dir, 'package_d_index.json'), 'old');
    const t = Date.now(), r = await download(dir, urls, get, 300);
    expect(Date.now() - t).toBeLessThan(2000);
    expect(r.saved).toEqual([urls[0]]);
    expect(r.failed.sort()).toEqual(urls.slice(1).sort());
    expect(fs.readFileSync(path.join(dir, 'package_d_index.json'), 'utf8')).toBe('old');
    expect(fs.readdirSync(dir).some((f) => f.endsWith('.part'))).toBe(false);
  });
  it('gives the engine only lists on disk, plus kinds it must handle itself', () => {
    fs.writeFileSync(path.join(dir, 'package_a_index.json'), '{}');
    expect(onDisk(dir, [...urls, 'file:///c:/x.json', 'https://e.example/package_e_index.tar.bz2', 'nonsense'])).toEqual([urls[0], 'file:///c:/x.json', 'https://e.example/package_e_index.tar.bz2']);
  });
});
