// Section sizes for the cases where the engine reports none: the program does not fit,
// or the core uses its own size script (ESP8266).
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import type { Section } from '../shared/api';

/** `size -A` prints "name size address"; the core's own patterns say which sections count. */
export function sumSections(out: string, pattern: string | undefined): number | undefined {
  if (!pattern) return undefined;
  let re: RegExp;
  try { re = new RegExp(pattern); } catch { return undefined; }
  let sum = 0, hit = false;
  for (const l of out.split(/\r?\n/)) { const m = re.exec(l); if (m?.[1]) { sum += Number(m[1]); hit = true; } }
  return hit ? sum : undefined;
}

export async function measure(buildPath: string, p: Record<string, string>): Promise<Section[]> {
  const elf = fs.existsSync(buildPath) ? fs.readdirSync(buildPath).find((f) => f.endsWith('.elf')) : undefined;
  if (!elf || !p['compiler.size.cmd']) return [];
  const base = path.join(p['compiler.path'] ?? '', p['compiler.size.cmd']);
  const exe = [base + '.exe', base].find((f) => fs.existsSync(f));
  if (!exe) return [];
  const out = await new Promise<string>((ok) => execFile(exe, ['-A', path.join(buildPath, elf)], { windowsHide: true }, (_e, o) => ok(o ?? '')));
  const flash = sumSections(out, p['recipe.size.regex']), ram = sumSections(out, p['recipe.size.regex.data']);
  const list: Section[] = [];
  if (flash !== undefined) list.push({ name: 'text', size: flash, max: Number(p['upload.maximum_size']) || 0 });
  if (ram !== undefined) list.push({ name: 'data', size: ram, max: Number(p['upload.maximum_data_size']) || 0 });
  return list;
}
