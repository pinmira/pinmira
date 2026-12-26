// Uses the Git program of the computer. A downloaded repository can carry settings and hooks that
// start other programs even on "git status", so those are found first and need the user's agreement.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { GitFile, GitState } from '../shared/api';

const SAFE_KEYS = /^(core\.(repositoryformatversion|filemode|bare|logallrefupdates|symlinks|ignorecase|autocrlf|eol|safecrlf|precomposeunicode|longpaths|quotepath)|remote\..+\.(url|pushurl|fetch|tagopt|prune)|branch\..+\.(remote|merge|rebase|vscode-merge-base|description)|user\.(name|email)|pull\.(rebase|ff)|push\.(default|autosetupremote)|init\.defaultbranch|color\..+|submodule\..+\.(url|active)|extensions\.objectformat|lfs\.repositoryformatversion)$/i;

/** Full path of Git. Windows would otherwise look into the folder of the project first. */
let found: string | undefined;
function program(): string {
  if (found && fs.existsSync(found)) return found;
  for (const d of (process.env.PATH ?? process.env.Path ?? '').split(path.delimiter)) {
    const f = path.join(d.replace(/"/g, ''), process.platform === 'win32' ? 'git.exe' : 'git');
    if (path.isAbsolute(f) && fs.existsSync(f)) return (found = f);
  }
  throw new Error('GIT_MISSING');
}
export async function git(dir: string, args: string[], input?: string): Promise<string> {
  const exe = program(), remote = /^(push|pull|fetch)$/.test(args[0]); // A big or slow transfer is not cut off.
  return new Promise((ok, fail) => {
    const p = execFile(exe, ['-c', 'core.quotepath=false', '-c', 'core.fsmonitor=false', '-c', 'safe.bareRepository=explicit', '-c', 'submodule.recurse=false', '-c', 'diff.ignoreSubmodules=all', '--no-pager', ...args], {
      cwd: dir, windowsHide: true, maxBuffer: 64 * 1024 * 1024, encoding: 'utf8', timeout: remote ? 0 : 120000, env: { ...process.env, GIT_TERMINAL_PROMPT: '0', GIT_OPTIONAL_LOCKS: '0', LC_ALL: 'C' },
    }, (e, out, err) => {
      if (!e) { ok(out); return; }
      if ((e as NodeJS.ErrnoException).code === 'ENOENT') fail(new Error('GIT_MISSING'));
      else if (/Please tell me who you are|unable to auto-detect email|empty ident/i.test(err)) fail(new Error('GIT_IDENTITY'));
      else if (/no upstream branch|does not have any commits|No configured push destination/i.test(err)) fail(new Error('GIT_NO_REMOTE'));
      else fail(new Error((err || out || e.message).trim().split(/\r?\n/).slice(-4).join('\n')));
    });
    if (input !== undefined) p.stdin!.end(input);
  });
}
/** The folder that holds the repository of a project, if there is one. */
export async function repoRoot(dir: string): Promise<string | undefined> {
  // Looked up by hand: Git is not started for folders without a repository.
  for (let d = path.resolve(dir); ; d = path.dirname(d)) { if (fs.existsSync(path.join(d, '.git'))) return d; if (path.dirname(d) === d) return undefined; }
}
/** Settings and hooks of the repository itself that can start programs. Reading them starts nothing. */
export async function gitRisks(root: string): Promise<string[]> {
  const keys = (await git(root, ['config', '--local', '--name-only', '--list', '-z'])).split('\0').filter(Boolean), out = keys.filter((k) => !SAFE_KEYS.test(k)).map((k) => 'git ' + k);
  const hooks = path.join(root, '.git', 'hooks');
  if (fs.existsSync(hooks)) for (const f of fs.readdirSync(hooks)) if (!f.endsWith('.sample') && !/readme/i.test(f)) out.push('hook ' + f);
  if (fs.statSync(path.join(root, '.git')).isFile() || fs.existsSync(path.join(root, '.git', 'commondir'))) out.push('git separate folder');
  return [...new Set(out)];
}

export function parseStatus(out: string): { branch: string; ahead: number; behind: number; remote: boolean; files: GitFile[] } {
  const parts = out.split('\0'), r = { branch: '', ahead: 0, behind: 0, remote: false, files: [] as GitFile[] };
  for (let i = 0; i < parts.length; i++) {
    const l = parts[i];
    if (l.startsWith('# branch.head ')) r.branch = l.slice(14);
    else if (l.startsWith('# branch.upstream ')) r.remote = true;
    else if (l.startsWith('# branch.ab ')) { const m = /\+(\d+) -(\d+)/.exec(l)!; r.ahead = Number(m[1]); r.behind = Number(m[2]); }
    else if (l.startsWith('? ')) r.files.push({ path: l.slice(2), state: 'new' });
    else if (l.startsWith('u ')) r.files.push({ path: l.split(' ').slice(10).join(' '), state: 'conflict' });
    else if (l.startsWith('1 ')) r.files.push({ path: l.split(' ').slice(8).join(' '), state: /D/.test(l.slice(2, 4)) ? 'deleted' : /A/.test(l.slice(2, 4)) ? 'new' : 'changed' });
    else if (l.startsWith('2 ')) { r.files.push({ path: l.split(' ').slice(9).join(' '), state: 'renamed', from: parts[i + 1] }); i++; }
  }
  return r;
}
export async function gitState(dir: string): Promise<GitState> {
  const root = await repoRoot(dir);
  if (!root) { await git(dir, ['--version']); return { root: '', branch: '', ahead: 0, behind: 0, remote: false, files: [], log: [] }; }
  // Only what belongs to the project, also when it is one folder of a bigger repository.
  const [status, log] = await Promise.all([
    git(root, ['status', '--porcelain=v2', '--branch', '-z', '--untracked-files=all', '--ignore-submodules=all', '--', path.relative(root, dir) || '.']),
    git(root, ['log', '-30', '--format=%h%x00%s%x00%an%x00%ct%x01', '--', path.relative(root, dir) || '.']).catch(() => ''),
  ]);
  return { root, ...parseStatus(status), log: log.split('\x01').map((x) => x.trim().split('\0')).filter((x) => x.length === 4).map(([hash, text, author, time]) => ({ hash, text, author, time: Number(time) * 1000 })) };
}
/** The file as it was at the last commit. */
export const gitOld = (root: string, file: string) => git(root, ['show', 'HEAD:' + file.replace(/\\/g, '/')]).catch(() => '');
export async function gitInit(dir: string) {
  await git(dir, ['init', '-b', 'main']);
  const f = path.join(dir, '.gitignore');
  if (!fs.existsSync(f)) fs.writeFileSync(f, 'build/\n*.pinmira-tmp\n');
}
export async function gitCommit(root: string, files: string[], text: string) {
  if (!files.length || !text.trim()) throw new Error('GIT_NOTHING');
  const list = files.join('\0') + '\0', from = ['--pathspec-from-file=-', '--pathspec-file-nul'];
  await git(root, ['--literal-pathspecs', 'add', '-A', ...from], list);
  await git(root, ['--literal-pathspecs', 'commit', '-m', text.trim(), '--only', ...from], list);
}
export async function gitIdentity(root: string, name: string, email: string) {
  await git(root, ['config', '--local', 'user.name', name]); await git(root, ['config', '--local', 'user.email', email]);
}
