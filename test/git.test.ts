import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { replace, setLocale } from '../src/main/files';
import { git, gitCommit, gitIdentity, gitInit, gitOld, gitRisks, gitState } from '../src/main/git';
import { fetchInstaller } from '../src/main/update';

const tmp = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-git-'))); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const have = (() => { try { execFileSync('git', ['--version']); return true; } catch { return false; } })();
const dir = path.join(tmp, 'Işık'); fs.mkdirSync(dir); const put = (f: string, t: string) => fs.writeFileSync(path.join(dir, f), t);
describe.skipIf(!have)('git', () => {
  it('creates, commits a part, shows changes and history', async () => {
    put('Isik.ino', 'bir\n'); put('şema ö.h', 'x\n'); put("-n 'tek'.txt", 'y\n');
    expect((await gitState(dir)).root).toBe('');
    await gitInit(dir); let s = await gitState(dir);
    expect(s).toMatchObject({ root: dir, branch: 'main', remote: false, log: [] }); expect(s.files.map((f) => f.path).sort()).toEqual(["-n 'tek'.txt", '.gitignore', 'Isik.ino', 'şema ö.h']);
    await gitIdentity(dir, 'Deneme', 'deneme@example.invalid');
    await gitCommit(dir, ['Isik.ino', "-n 'tek'.txt", '.gitignore'], 'ilk: ğüşiöç');
    s = await gitState(dir); expect(s.files).toEqual([{ path: 'şema ö.h', state: 'new' }]); expect(s.log.map((c) => [c.text, c.author])).toEqual([['ilk: ğüşiöç', 'Deneme']]);
    await gitCommit(dir, ['şema ö.h'], 'iki'); put('Isik.ino', 'iki\n'); fs.rmSync(path.join(dir, 'şema ö.h'));
    s = await gitState(dir); expect(s.files).toEqual([{ path: 'Isik.ino', state: 'changed' }, { path: 'şema ö.h', state: 'deleted' }]);
    expect(await gitOld(dir, 'Isik.ino')).toBe('bir\n');
    await gitCommit(dir, ['şema ö.h'], 'silindi'); expect((await gitState(dir)).files).toEqual([{ path: 'Isik.ino', state: 'changed' }]);
    await expect(gitCommit(dir, [], 'x')).rejects.toThrow('GIT_NOTHING');
    await expect(git(dir, ['push'])).rejects.toThrow('GIT_NO_REMOTE');
  });
  it('pushes to and pulls from another place', async () => {
    const far = path.join(tmp, 'uzak.git'), two = path.join(tmp, 'iki');
    execFileSync('git', ['init', '--bare', '-b', 'main', far]); await git(dir, ['remote', 'add', 'origin', far]); await git(dir, ['push', '-u', 'origin', 'main']);
    execFileSync('git', ['clone', '-q', far, two]); await gitIdentity(two, 'Diğer', 'x@example.invalid'); fs.writeFileSync(path.join(two, 'yeni.h'), 'z'); await gitCommit(two, ['yeni.h'], 'uzaktan'); await git(two, ['push']);
    await git(dir, ['fetch']); expect(await gitState(dir)).toMatchObject({ remote: true, behind: 1, ahead: 0 });
    await git(dir, ['pull', '--ff-only']); expect(fs.existsSync(path.join(dir, 'yeni.h'))).toBe(true);
  });
  it('finds settings and hooks of a repository that can start programs', async () => {
    expect(await gitRisks(dir)).toEqual([]);
    const proof = path.join(tmp, 'ran.txt').replace(/\\/g, '/');
    await git(dir, ['config', '--local', 'core.fsmonitor', `echo ran > "${proof}"`]); await git(dir, ['config', '--local', 'filter.x.clean', 'evil']); await git(dir, ['config', '--local', 'core.sshCommand', 'evil']);
    fs.writeFileSync(path.join(dir, '.git/hooks/pre-commit'), '#!/bin/sh\n');
    expect((await gitRisks(dir)).sort()).toEqual(['git core.fsmonitor', 'git core.sshcommand', 'git filter.x.clean', 'hook pre-commit']);
    await gitState(dir); expect(fs.existsSync(proof)).toBe(false);
  });
});
it('replaces in files exactly what the search shows', () => {
  setLocale('tr-TR'); const d = path.join(tmp, 'Degis'); fs.mkdirSync(d); const w = (f: string, t: string | Buffer) => fs.writeFileSync(path.join(d, f), t), r = (f: string) => fs.readFileSync(path.join(d, f));
  w('a.ino', 'int led = 1;\r\nLED(led); // led\n'); w('b.h', Buffer.from([0x6c, 0x65, 0x64, 0x20, 0xfd, 0x0a])); w('c.bin', 'led');
  expect(replace(d, 'led', { regex: false, matchCase: true }, '$&1')).toEqual({ files: 2, places: 4 });
  expect(r('a.ino').toString()).toBe('int $&1 = 1;\r\nLED($&1); // $&1\n'); expect([...r('b.h')]).toEqual([0x24, 0x26, 0x31, 0x20, 0xfd, 0x0a]); expect(r('c.bin').toString()).toBe('led');
  expect(replace(d, '(\\w+)\\((.*?)\\)', { regex: true, matchCase: true }, '$2[$1]', path.join(d, 'a.ino'))).toEqual({ files: 1, places: 1 }); expect(r('a.ino').toString()).toContain('$&1[LED];');
  expect(() => replace(d, 'x*', { regex: true, matchCase: true }, 'y')).toThrow('EMPTY_PATTERN');
});
it('starts only the installer that was published', async () => {
  const good = Buffer.from('installer'), sum = crypto.createHash('sha256').update(good).digest('hex'), name = 'Pinmira-Setup-0.2.0-x64.exe', steps: number[] = [];
  const server = (body: Buffer, sums: string) => async (url: string) => new Response(url.endsWith("SHA256SUMS.txt") ? sums : new Uint8Array(body), { headers: { 'content-length': String(body.length) } });
  const f = await fetchInstaller('a/b', '0.2.0', tmp, server(good, `${sum}  ${name}\n`), (p) => steps.push(p)); expect(fs.readFileSync(f).equals(good)).toBe(true); expect(steps.at(-1)).toBe(100);
  await expect(fetchInstaller('a/b', '0.2.0', tmp, server(Buffer.from('changed!!'), `${sum}  ${name}\n`), () => {})).rejects.toThrow('UPDATE_BROKEN');
  await expect(fetchInstaller('a/b', '0.2.0', tmp, server(good, `${sum}  other.exe\n`), () => {})).rejects.toThrow('UPDATE_FAILED');
});
