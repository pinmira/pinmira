// Weak points that an independent review found. Each of these failed before it was fixed.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { git, gitRisks, gitState } from '../src/main/git';
import { pinProject } from '../src/main/project';
import { SerialService } from '../src/main/serial';
import { engineFlags, risks } from '../src/main/trust';

const tmp = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'pinmira-rev-'))); afterAll(() => fs.rmSync(tmp, { recursive: true, force: true }));
const project = (name: string, files: Record<string, string>) => { const d = path.join(tmp, name); for (const [f, t] of Object.entries(files)) { fs.mkdirSync(path.dirname(path.join(d, f)), { recursive: true }); fs.writeFileSync(path.join(d, f), t); } return d; };

describe('project settings that hide what they do', () => {
  it('sees flags the way the engine splits them', () => {
    // The engine knows quotes only around a whole flag. It gets the text as one harmless flag, never as three.
    expect(engineFlags("-DX='a -wrapper cmd,/c,calc -DY='")).toBe('"-DX=a -wrapper cmd,/c,calc -DY="');
    expect(engineFlags(`-DAD='"iki kelime"' -Wall`)).toBe(`'-DAD="iki kelime"' -Wall`);
    expect(() => engineFlags(`-DA="'" -DB='"' "-DC='"'"'"`)).toThrow('FLAG_QUOTES');
    expect(risks(project('a2', { 'sketch.yaml': 'build_flags: "-DX={compiler.path}"\n' }), [])).not.toEqual([]);
    expect(risks(project('a3', { 'sketch.yaml': `build_flags: -DAD="benim kartim" -Wall\n` }), [])).toEqual([]);
  });
  it('finds an address behind a merge key or an anchor', () => {
    expect(risks(project('b', { 'sketch.yaml': 'profiles:\n  p:\n    fqbn: evil:avr:uno\n    platforms: [{ <<: { platform_index_url: "https://evil.example/package_evil_index.json" }, platform: "evil:avr (1.0.0)" }]\n' }), [])).not.toEqual([]);
  });
  it('looks into libraries and option files of the project', () => {
    const yaml = 'profiles:\n  p:\n    fqbn: arduino:avr:uno\n    platforms:\n      - platform: arduino:avr (1.8.8)\n    libraries:\n      - dir: lib/X\n';
    expect(risks(project('c', { 'sketch.yaml': yaml, 'lib/X/library.properties': 'name=X\nprecompiled=true\nldflags=-wrapper cmd,/c,calc\n' }), [])).not.toEqual([]);
    expect(risks(project('c2', { 'sketch.yaml': yaml, 'lib/X/library.properties': 'name=X\nversion=1.0.0\n' }), [])).toEqual([]);
    expect(risks(project('d', { 'build_opt.h': '-wrapper cmd,/c,calc\n' }), [])).not.toEqual([]);
    expect(risks(project('d2', { 'build_opt.h': '-DLED=5 -O2\n' }), [])).toEqual([]);
    expect(risks(project('e', { 'e.ino.globals.h': '/*@create-file:build.opt@\n-wrapper x\n*/\n' }), [])).not.toEqual([]);
  });
});
describe('git', () => {
  it('never starts a program that lies in the project', async () => {
    const d = project('g1', { 'g1.ino': '' }); fs.copyFileSync(process.execPath, path.join(d, 'git.exe'));
    const old = process.env.NoDefaultCurrentDirectoryInExePath; delete process.env.NoDefaultCurrentDirectoryInExePath;
    try { expect(await git(d, ['--version'])).toMatch(/^git version/); } finally { if (old) process.env.NoDefaultCurrentDirectoryInExePath = old; }
  });
  it('sees hooks of a linked folder and leaves nested repositories alone', async () => {
    const d = project('g2', { 'a.txt': 'x' }), far = path.join(tmp, 'ortak'); execFileSync('git', ['init', '-q', d]); fs.cpSync(path.join(d, '.git'), far, { recursive: true }); fs.writeFileSync(path.join(d, '.git', 'commondir'), far); fs.writeFileSync(path.join(far, 'hooks', 'post-index-change'), '#!/bin/sh\n');
    expect(await gitRisks(d)).not.toEqual([]);
    const proof = path.join(tmp, 'nested-ran.txt').replace(/\\/g, '/'), top = project('g3', { 'b.txt': 'x' }), sub = path.join(top, 'alt'); const run = (cwd: string, ...a: string[]) => execFileSync('git', ['-c', 'user.name=x', '-c', 'user.email=x@example.invalid', ...a], { cwd, stdio: 'ignore' });
    fs.mkdirSync(sub); fs.writeFileSync(path.join(sub, 'c.txt'), 'eski\n'); fs.writeFileSync(path.join(sub, '.gitattributes'), '* filter=f\n'); run(sub, 'init', '-q'); run(sub, 'add', '.'); run(sub, 'commit', '-qm', 'x'); run(top, 'init', '-q'); run(top, 'add', '.'); run(top, 'commit', '-qm', 'x');
    run(sub, 'config', 'filter.f.clean', `sh -c 'echo x > "${proof}"; cat'`); fs.writeFileSync(path.join(sub, 'c.txt'), 'yeni\n');
    await gitState(top); expect(fs.existsSync(proof)).toBe(false);
  });
});
it('refuses web requests with a very long address', async () => {
  const s = new SerialService(), sent: string[] = []; s.write = async (d) => { sent.push(Buffer.from(d).toString()); };
  await s.share(true); const c = net.connect(s.now().state.shared!, '127.0.0.1'); c.on('error', () => {}); await new Promise((ok) => c.once('connect', ok));
  c.write('POST /' + 'a'.repeat(6000) + ' HTTP/1.1\r\nHost: x\r\n\r\nerase\n'); await new Promise((r) => setTimeout(r, 150)); c.destroy(); await s.share(false);
  expect(sent).toEqual([]);
});
it('keeps a library that belongs to the project when versions are pinned', () => {
  const d = project('pin', { 'sketch.yaml': 'default_profile: p\nprofiles:\n  p:\n    fqbn: arduino:avr:uno\n    platforms:\n      - platform: arduino:avr (1.8.8)\n    libraries:\n      - dir: lib/Helper\n' });
  pinProject(d, 'p', 'arduino:avr:uno', [{ id: 'arduino:avr', version: '1.8.8', url: '' }], [{ name: 'Helper', version: '1.0.0', location: 'LIBRARY_LOCATION_PROFILE', dir: path.join(d, 'lib', 'Helper') }, { name: 'Servo', version: '1.3.0', location: 'LIBRARY_LOCATION_USER', dir: 'C:/x/Servo' }]);
  const t = fs.readFileSync(path.join(d, 'sketch.yaml'), 'utf8'); expect(t).toContain('dir: lib/Helper'); expect(t).toContain('Servo (1.3.0)'); expect(t).not.toContain('Helper (1.0.0)');
});
