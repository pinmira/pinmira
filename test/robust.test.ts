// What happens when something goes wrong: locked files, damaged messages, closed ports, tools of another version.
import { EventEmitter } from 'node:events';
import crypto from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, afterEach, describe, expect, it, vi } from 'vitest';
import type { Firmware } from '../src/shared/api';

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-robust-')); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true })); afterEach(() => vi.restoreAllMocks());
vi.mock('electron', () => ({ app: { isPackaged: false, getAppPath: () => path.resolve(import.meta.dirname, '..'), getPath: (n: string) => path.join(tmp, n), getLocale: () => 'en-US' }, net: {}, session: {} }));
const { FolderProvider } = await import('../src/main/cloud');
const { DebugSession } = await import('../src/main/debug');
const { Engine } = await import('../src/main/engine');
const { setLocale, swapIn } = await import('../src/main/files');
const { guidePage } = await import('../src/main/languages');
const { CodeService } = await import('../src/main/lsp');
const { install, PyBoard } = await import('../src/main/micropython');
const { getDrafts, setDrafts, setSettings } = await import('../src/main/settings');
const { parseSvd } = await import('../src/main/svd');
const { createTest } = await import('../src/main/tests');
const { fetchInstaller } = await import('../src/main/update');
const { wifiWrite } = await import('../src/main/wifi');
const { useLanguage } = await import('../src/shared/lang');
const { mergeList } = await import('../src/shared/merge');
const { Repl } = await import('../src/shared/python');
const { inTurn } = await import('../src/shared/turn');
type Serial = import('../src/main/serial').SerialService;

const fail = (code: string) => Object.assign(new Error(code + ': locked'), { code });
/** Lets the first `times` swaps fail, as a virus scanner does. */
const lock = (times: number, code = 'EPERM') => { const real = fs.renameSync; let n = 0; return vi.spyOn(fs, 'renameSync').mockImplementation((a, b) => { if (n++ < times) throw fail(code); real(a, b); }); };
const left = (d: string) => fs.readdirSync(d).filter((f) => /\.(tmp|pinmira-part|pinmira-tmp)$/.test(f));

describe('files another program holds', () => {
  it('tries the swap again', () => {
    for (const code of ['EPERM', 'EACCES', 'EBUSY']) { const f = path.join(tmp, code), s = lock(2, code); swapIn(f, 'new', { tmp: f + '.tmp', direct: false }); expect(s).toHaveBeenCalledTimes(3); expect(fs.readFileSync(f, 'utf8')).toBe('new'); s.mockRestore(); }
    const s = lock(1, 'EXDEV'); expect(() => swapIn(path.join(tmp, 'x'), 'x', { tmp: path.join(tmp, 'x.tmp'), direct: false })).toThrow('EXDEV'); expect(s).toHaveBeenCalledTimes(1); expect(left(tmp)).toEqual([]);
  });
  it('saves settings and unsaved text even when the swap never works', () => {
    lock(Infinity); setSettings({ fontSize: 21 }); setDrafts('P', { 'a.ino': { text: 'x', base: '' } });
    const d = path.join(tmp, 'userData'); expect(JSON.parse(fs.readFileSync(path.join(d, 'settings.json'), 'utf8')).fontSize).toBe(21); expect(JSON.parse(fs.readFileSync(path.join(d, 'drafts.json'), 'utf8')).P['a.ino'].text).toBe('x'); expect(getDrafts('P')['a.ino'].text).toBe('x'); expect(left(d)).toEqual([]);
  });
  it('keeps the old file in the cloud folder rather than half a new one', async () => {
    const d = path.join(tmp, 'cloud', 'P'); fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(path.join(d, 'a'), 'old'); const p = new FolderProvider(path.dirname(d));
    const s = lock(Infinity); await expect(p.write('P', 'a', Buffer.from('new'))).rejects.toThrow('EPERM'); expect(fs.readFileSync(path.join(d, 'a'), 'utf8')).toBe('old'); expect(left(d)).toEqual([]); s.mockRestore();
    lock(1); await p.write('P', 'a', Buffer.from('new')); expect(fs.readFileSync(path.join(d, 'a'), 'utf8')).toBe('new'); expect(left(d)).toEqual([]);
  });
});

describe('MicroPython on ESP boards', () => {
  const esp = (mcu: string): Firmware => ({ id: 'X', name: 'X', vendor: 'X', mcu, version: '1', how: 'esp', file: '/resources/firmware/X.bin', at: 0x1000 } as Firmware);
  const exe = process.platform === 'win32' ? 'esptool.exe' : 'esptool';
  /** Installs with these versions of esptool in the ESP32 package; gives the command lines that were run. */
  const go = async (mcu: string, versions: string[]) => {
    const root = fs.mkdtempSync(path.join(tmp, 'esp-')), runs: string[][] = [], image = Buffer.alloc(200000, 0xe9);
    for (const v of versions) { const d = path.join(root, 'esp32', 'tools', 'esptool_py', v); fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(path.join(d, exe), ''); }
    await install(esp(mcu), { port: 'COM9', packages: root, tools: path.join(root, 't'), get: async (u) => (u.includes('micropython.org') ? new Response(image) : new Response('', { status: 404 })), board: {} as InstanceType<typeof PyBoard>, serial: {} as Serial, log: () => {}, run: async (e, a) => { runs.push([path.basename(path.dirname(e)), ...a.slice(6)]); }, major: async (e) => Number(path.basename(path.dirname(e)).split('.')[0]) });
    return runs.map((r) => r.map((x) => (x.endsWith('X.bin') ? 'X.bin' : x)).join(' '));
  };
  it('speaks the language of the esptool that is there', async () => {
    expect(await go('esp32', ['5.3.1'])).toEqual(['5.3.1 write-flash --erase-all 0x1000 X.bin']);
    expect(await go('esp32', ['4.5.1'])).toEqual(['4.5.1 --after no_reset erase_flash', '4.5.1 write_flash 0x1000 X.bin']);
    expect(await go('esp32', ['4.5.1', '5.3.1'])).toEqual(['5.3.1 write-flash --erase-all 0x1000 X.bin']); // The newer one, wherever it lies.
  });
  it('gets version 5 when the old one does not know the chip or does not run', async () => { await expect(go('esp32c5', ['4.5.1'])).rejects.toThrow('PYTHON_ESPTOOL'); await expect(go('esp32', ['0.0.0'])).rejects.toThrow('PYTHON_ESPTOOL'); });
  it('stops quietly when the port is closed, but reports other faults', async () => {
    const board = (m: string) => new PyBoard(Object.assign(new EventEmitter(), { write: async () => { throw new Error(m); } }) as unknown as Serial, () => undefined);
    await expect(board('PORT_CLOSED').stop()).resolves.toBeUndefined(); await expect(board('broken').stop()).rejects.toThrow('broken');
  });
  it('refuses file content that is no clean hex', async () => {
    const get = (out: string) => { const r = new Repl({ write: () => {}, pause: () => {}, now: () => 0 }); r.exec = async () => ({ out, error: '' }); return r.get('a'); };
    expect([...await get('00ff\r\n7F\r\n')]).toEqual([0, 255, 127]); expect((await get('')).length).toBe(0);
    for (const x of ['00f', '00zz', 'hello!']) await expect(get(x), x).rejects.toThrow('PYTHON_READ');
  });
});

describe('the code checker', () => {
  const packet = (o: unknown) => { const s = Buffer.from(JSON.stringify(o)); return Buffer.concat([Buffer.from(`Content-Length: ${s.length}\r\n\r\n`), s]); };
  it('goes on after a damaged message', async () => {
    const c = new CodeService('') as any, got: unknown[] = []; for (const id of [1, 2, 3]) c.waiting.set(id, { ok: (v: unknown) => got.push(v), fail: () => {} });
    c.read(Buffer.from('Content-Length: x\r\n\r\n')); c.read(packet({ id: 1, result: 'a' }));
    c.read(Buffer.concat([Buffer.from('Nonsense: 1\r\n\r\n'), packet({ id: 2, result: 'b' })])); c.read(Buffer.concat([Buffer.from('Content-Length: 3\r\n\r\n{x}'), packet({ id: 3, result: 'c' })]));
    expect(got).toEqual(['a', 'b', 'c']);
  });
  it('gets files in an old code page as readable text', async () => {
    const d = path.join(tmp, 'Eski'), b = path.join(tmp, 'eski-build'), f = path.join(d, 'a.cpp'); fs.mkdirSync(d); fs.mkdirSync(path.join(b, 'sketch'), { recursive: true }); fs.writeFileSync(f, Buffer.from([0x2f, 0x2f, 0x73, 0xfd, 0x63, 0x61, 0x6b, 0x0a])); setLocale('tr-TR');
    const main = path.join(b, 'sketch', 'Eski.ino.cpp'), copy = path.join(b, 'sketch', 'a.cpp'); fs.writeFileSync(main, '');
    fs.writeFileSync(path.join(b, 'compile_commands.json'), JSON.stringify([main, copy].map((file) => ({ directory: b, arguments: ['no-such-g++', '-c', file], file }))));
    vi.stubEnv('PINMIRA_CLANGD', process.execPath); const c = new CodeService('') as any, seen: string[] = []; c.sketch = d; c.proc = {}; c.ready = Promise.resolve(); c.notify = () => {}; c.sync = (_f: string, t: string) => seen.push(t);
    await c.load(d, b); vi.unstubAllEnvs(); expect(seen).toContain('//sıcak\n');
  });
});

describe('debugging', () => {
  it('says nothing about a pause after the session has ended', async () => {
    const session = () => { const s = new DebugSession() as any, states: string[] = []; s.on('state', (x: { status: string }) => states.push(x.status)); let open = () => {}; const gate = new Promise<void>((ok) => { open = ok; }); s.gdb = { exited: true, command: async (c: string) => { if (c.startsWith('-stack-list-frames')) await gate; return { stack: [], variables: [], 'register-names': [], 'register-values': [] }; } }; return { s, states, open }; };
    const a = session(), late = a.s.report({ reason: 'breakpoint-hit' }); await a.s.stop(); a.open(); await late; expect(a.states).toEqual(['off']);
    const b = session(), normal = b.s.report({ reason: 'breakpoint-hit' }); b.open(); await normal; expect(b.states).toEqual(['paused']);
  });
  it('builds and starts with the board and the versions of the profile', async () => {
    const e = new Engine() as any, asked: [string, any][] = [], sketch = path.join(tmp, 'Profil'); fs.mkdirSync(sketch); vi.stubEnv('PINMIRA_WORK', path.join(tmp, 'work'));
    e.instance = 'shared'; e.stream = async (n: string, r: unknown) => { asked.push([n, r]); };
    e.unary = async (n: string, r: any) => { asked.push([n, r]); return n === 'Create' ? { instance: 'own' } : n === 'LoadSketch' ? { sketch: { main_file: '', default_fqbn: '', default_port: '', default_profile: { name: 'p' }, profiles: [{ name: 'p', fqbn: 'a:b:c', platforms: [], libraries: [] }] } } : n === 'BoardDetails' ? { name: '', fqbn: r.fqbn, version: '', build_properties: ['compiler.optimization_flags.debug=-Og'], config_options: [], programmers: [] } : n === 'GetDebugConfig' ? { executable: process.execPath, toolchain_path: '', toolchain_prefix: '', server_path: '', svd_file: '' } : {}; };
    const of = (n: string) => asked.filter(([x]) => x === n).map(([, r]) => r);
    const built = await e.compile({ sketch, fqbn: 'x:y:z', profile: 'p', debug: true }); expect(built.error).toBeUndefined(); expect(built.profile).toBe('p');
    expect(of('Init')).toEqual([{ instance: 'own', profile: 'p', sketch_path: sketch }]); expect(of('Compile')[0]).toMatchObject({ instance: 'own', fqbn: 'a:b:c', optimize_for_debug: true });
    await e.debugConfig({ sketch, fqbn: 'x:y:z', profile: 'p' }); expect(of('GetDebugConfig')[0]).toMatchObject({ instance: 'own', fqbn: 'a:b:c', import_dir: built.buildPath });
    asked.length = 0; const plain = await e.compile({ sketch, fqbn: 'x:y:z', debug: true }); await e.debugConfig({ sketch, fqbn: 'x:y:z' }); expect(plain.buildPath).not.toBe(built.buildPath); expect(of('Create')).toEqual([]); expect(of('GetDebugConfig')[0]).toMatchObject({ instance: 'shared', fqbn: 'x:y:z', import_dir: plain.buildPath }); vi.unstubAllEnvs();
  });
  it('reads a register file whose entries derive from each other in a circle', () => {
    const p = (n: string, from: string) => `<peripheral derivedFrom="${from}"><name>${n}</name><baseAddress>0x10</baseAddress><registers><register><name>${n}R</name><addressOffset>0</addressOffset></register></registers></peripheral>`;
    expect(parseSvd(`<device><peripherals>${p('A', 'B')}${p('B', 'C')}${p('C', 'A')}</peripherals></device>`).map((x) => x.name)).toEqual(['A', 'B', 'C']);
  });
});

describe('small things', () => {
  it('opens the guide only in a language that exists', () => { for (const id of ['../../x', 'zz', '']) expect(path.basename(guidePage(id)), id).toBe('en.html'); expect(path.basename(guidePage('tr'))).toBe('tr.html'); expect(path.basename(guidePage('de'))).toBe('de.html'); });
  it('names the tests of a new test file in the language of the user', () => {
    const d = path.join(tmp, 'Test'); fs.mkdirSync(d); const text = (id: string) => { useLanguage(id); return fs.readFileSync(createTest(d, 'in_' + id), 'utf8').match(/TEST\(\w+\)/g); };
    expect(text('tr')).toEqual(['TEST(toplama)', 'TEST(ondalik)']); expect(text('en')).toEqual(['TEST(addition)', 'TEST(decimal)']); expect(text('de')).toEqual(['TEST(addition)', 'TEST(decimal)']);
  });
  it('writes neither firmware nor certificates when none are named', async () => { const get = vi.fn(); for (const hosts of [undefined, [], [' ']]) await expect(wifiWrite(tmp, get, { fqbn: 'a:b:c', port: 'COM9', hosts }, () => {})).rejects.toThrow('WIFI_HOST'); expect(get).not.toHaveBeenCalled(); });
  it('leaves nothing behind when the new version does not arrive in one piece', async () => {
    const dir = path.join(tmp, 'update'), data = Buffer.from('setup'), sum = crypto.createHash('sha256').update(data).digest('hex').toUpperCase(); fs.mkdirSync(dir);
    const load = (body: () => BodyInit) => fetchInstaller('a/b', '1.0.0', dir, async (u) => new Response(u.endsWith('SHA256SUMS.txt') ? `${sum}  Pinmira-Setup-1.0.0-x64.exe\n` : body()), () => {});
    await expect(load(() => new ReadableStream({ start(c) { c.enqueue(new Uint8Array(3)); }, pull() { throw new Error('line broke'); } }))).rejects.toThrow('line broke'); expect(fs.readdirSync(dir)).toEqual([]);
    await expect(load(() => 'other')).rejects.toThrow('UPDATE_BROKEN'); expect(fs.readdirSync(dir)).toEqual([]);
    expect(fs.readFileSync(await load(() => data), 'utf8')).toBe('setup');
  });
  it('does jobs in turn, also after one that failed', async () => {
    const turn = inTurn(), log: string[] = [], job = (n: string, bad = false) => turn(async () => { log.push(n + '+'); await new Promise((ok) => setTimeout(ok, 5)); log.push(n + '-'); if (bad) throw new Error(n); return n; });
    const r = await Promise.allSettled([job('a'), job('b', true), job('c')]); expect(log).toEqual(['a+', 'a-', 'b+', 'b-', 'c+', 'c-']); expect(r.map((x) => x.status)).toEqual(['fulfilled', 'rejected', 'fulfilled']);
  });
  it('takes over addresses that were added elsewhere and keeps what is being typed', () => {
    expect(mergeList(['a', 'b'], ['a', 'b', 'c'], ['a', 'b'])).toEqual(['a', 'b', 'c']); expect(mergeList(['a', 'b'], ['a', 'c'], ['a', 'b', 'mine'])).toEqual(['a', 'mine', 'c']); expect(mergeList(['a'], ['a', 'c'], ['c'])).toEqual(['c']);
  });
  it('makes the programs that come along runnable outside Windows', async () => {
    const { tools } = await import('../scripts/tools.mjs' as string), from = path.join(tmp, 'from'), bin = path.join(tmp, 'bin'); fs.mkdirSync(path.join(from, 'clangd_23.1.0', 'bin'), { recursive: true }); fs.mkdirSync(bin);
    for (const f of ['arduino-cli', 'arduino-cli.exe', 'LICENSE.txt', 'clangd_23.1.0/bin/clangd', 'clangd_23.1.0/bin/clangd.exe']) fs.writeFileSync(path.join(from, f), '');
    vi.spyOn(fs, 'cpSync').mockImplementation(() => {}); const s = vi.spyOn(fs, 'chmodSync').mockImplementation(() => {}), all = (t: string) => { s.mockClear(); for (const x of Object.values(tools) as any[]) x.install(from, bin, t); return s.mock.calls.map(([f, m]) => [path.relative(bin, String(f)).replace(/\\/g, '/'), m]); };
    expect(all('linux-x64')).toEqual([['arduino-cli', 0o755], ['clangd/bin/clangd', 0o755]]); expect(all('win32-x64')).toEqual([]);
  });
});
