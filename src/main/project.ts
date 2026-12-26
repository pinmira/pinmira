// Reads and writes sketch.yaml ourselves. The engine's own writer drops comments and can
// corrupt settings, and it crashes on some malformed files, so files are checked first.
import fs from 'node:fs';
import path from 'node:path';
import { writeText } from './files';
import { isMap, isSeq, parseDocument } from 'yaml';
import type { UsedLibrary, UsedPlatform } from '../shared/api';

export const projectFile = (dir: string) => ['sketch.yaml', 'sketch.yml'].map((n) => path.join(dir, n)).find((f) => fs.existsSync(f)) ?? path.join(dir, 'sketch.yaml');

export function checkProject(text: string): string | undefined {
  const doc = parseDocument(text);
  if (doc.errors.length) return doc.errors[0].message;
  const root = doc.toJS() as Record<string, unknown> | null;
  if (root === null) return undefined;
  if (typeof root !== 'object' || Array.isArray(root)) return 'sketch.yaml: expected "key: value" lines';
  const profiles = root.profiles as Record<string, { fqbn?: unknown; platforms?: unknown; libraries?: unknown }> | null | undefined;
  if (profiles !== undefined && profiles !== null && (typeof profiles !== 'object' || Array.isArray(profiles))) return 'sketch.yaml: "profiles" must be a map';
  for (const [name, p] of Object.entries(profiles ?? {})) {
    if (!p || typeof p !== 'object') return `sketch.yaml: profile "${name}" is empty`;
    if (typeof p.fqbn !== 'string') return `sketch.yaml: profile "${name}" has no fqbn`;
    if (p.platforms !== undefined && (!Array.isArray(p.platforms) || !p.platforms.length)) return `sketch.yaml: profile "${name}" has an empty platform list`;
    if (p.libraries !== undefined && p.libraries !== null && !Array.isArray(p.libraries)) return `sketch.yaml: libraries of profile "${name}" must be a list`;
  }
  if (root.default_profile !== undefined && !(String(root.default_profile) in (profiles ?? {}))) return `sketch.yaml: default_profile "${root.default_profile}" does not exist`;
  return undefined;
}
export function checkProjectFile(dir: string) {
  const f = projectFile(dir);
  const problem = fs.existsSync(f) ? checkProject(fs.readFileSync(f, 'utf8')) : undefined;
  if (problem) throw new Error(problem);
}

export function readFlags(dir: string): string {
  const f = projectFile(dir);
  if (!fs.existsSync(f)) return '';
  const v = (parseDocument(fs.readFileSync(f, 'utf8')).toJS() as Record<string, unknown> | null)?.build_flags;
  return typeof v === 'string' ? v.replace(/\s+/g, ' ').trim() : '';
}
/** The engine ignores this key, so the project still opens in other tools. */
export function withFlags(text: string, flags: string): string {
  const doc = parseDocument(text || '{}'), value = flags.replace(/\s+/g, ' ').trim();
  if (doc.errors.length) throw new Error(doc.errors[0].message);
  if (!isMap(doc.contents)) doc.contents = doc.createNode({}) as never;
  if (isMap(doc.contents)) doc.contents.flow = false;
  if (value) doc.set('build_flags', value); else doc.delete('build_flags');
  return isMap(doc.contents) && !doc.contents.items.length ? '' : doc.toString();
}
export function writeFlags(dir: string, flags: string) {
  const f = projectFile(dir), had = fs.existsSync(f), next = withFlags(had ? fs.readFileSync(f, 'utf8') : '', flags);
  if (had || next) writeText(f, next);
}

/** Adds or replaces one profile and keeps everything else, comments included. */
export function withProfile(text: string, name: string, fqbn: string, platforms: UsedPlatform[], libraries: UsedLibrary[]): string {
  const doc = parseDocument(text || '{}');
  if (doc.errors.length) throw new Error(doc.errors[0].message);
  if (!isMap(doc.contents)) doc.contents = doc.createNode({}) as never;
  if (isMap(doc.contents)) doc.contents.flow = false;
  if (!isMap(doc.get('profiles'))) doc.set('profiles', doc.createNode({}));
  const profiles = doc.get('profiles') as { flow?: boolean };
  profiles.flow = false;
  const value: Record<string, unknown> = {
    fqbn,
    platforms: platforms.map((p) => ({ platform: `${p.id} (${p.version})`, ...(p.url && !/downloads\.arduino\.cc/.test(p.url) ? { platform_index_url: p.url } : {}) })),
  };
  // Libraries that lie in the project itself stay as they are.
  const before = doc.getIn(['profiles', name, 'libraries']), local = isSeq(before) ? (before.toJSON() as unknown[]).filter((l) => !!l && typeof l === 'object') : [];
  const list = [...local, ...libraries.map((l) => `${l.name} (${l.version})`)];
  if (list.length) value.libraries = list;
  // Settings the user added to this profile, such as port, stay in place.
  const old = doc.getIn(['profiles', name]);
  if (isMap(old)) {
    for (const [k, v] of Object.entries(value)) doc.setIn(['profiles', name, k], doc.createNode(v));
    if (!list.length && isSeq(old.get('libraries'))) old.delete('libraries');
  } else doc.setIn(['profiles', name], doc.createNode(value));
  doc.set('default_profile', name);
  return doc.toString();
}
export function pinProject(dir: string, name: string, fqbn: string, platforms: UsedPlatform[], libraries: UsedLibrary[]) {
  if (!platforms.length) throw new Error('No platform information in the last build');
  const inside = (l: UsedLibrary) => { const r = l.dir ? path.relative(dir, l.dir) : '..'; return !!r && !r.startsWith('..') && !path.isAbsolute(r); };
  const own = libraries.filter((l) => !inside(l)).filter((l) => l.location === 'LIBRARY_LOCATION_USER' || l.location === 'LIBRARY_LOCATION_PROFILE');
  const added = own.filter((l) => l.version), skipped = own.filter((l) => !l.version);
  const f = projectFile(dir), text = fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : '';
  const next = withProfile(text, name, fqbn, platforms, added);
  const problem = checkProject(next);
  if (problem) throw new Error(problem);
  writeText(f, next);
  return { added: added.map((l) => `${l.name} ${l.version}`), skipped: skipped.map((l) => l.name) };
}
