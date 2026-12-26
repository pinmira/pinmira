import fs from 'node:fs';
import path from 'node:path';
import { findUses, parsePins, type Pin, type PinUse } from '../shared/pins';

const read = (f: string) => ({ name: f, text: fs.readFileSync(f, 'latin1') });

/** Pins of the selected board, from the files of the installed package, and their use in the project. */
export function readPins(p: Record<string, string>, sketch?: string): { pins: Pin[]; uses: PinUse[] } {
  const dir = p['build.variant.path'];
  if (!dir || !fs.existsSync(dir)) return { pins: [], uses: [] };
  let names = fs.readdirSync(dir).filter((f) => /\.(h|c|cpp)$/i.test(f));
  // STM32 folders hold several boards; keep the one that is selected.
  const own = p['build.variant_h']?.replace(/\\?"/g, '');
  if (own && names.includes(own)) names = names.filter((f) => !/^variant_.*\.h$/i.test(f) || f === own);
  // A variant can be a few changes on top of another one: the Nano only includes the file of the Uno.
  const files: { name: string; text: string }[] = [], seen = new Set<string>();
  const add = (f: string) => {
    if (seen.has(f) || seen.size > 40 || !fs.existsSync(f)) return;
    seen.add(f); const x = read(f);
    for (const m of x.text.matchAll(/^\s*#\s*include\s+"(\.\.[^"]+)"/gm)) add(path.resolve(path.dirname(f), m[1]));
    files.push(x);
  };
  for (const n of names) add(path.join(dir, n));
  const mcu = p['build.mcu'] ?? '';
  const defines = ['ARDUINO', `__AVR_${mcu}__`, `ARDUINO_${p['build.board'] ?? ''}`, ...[...(p['build.extra_flags'] ?? '').matchAll(/-D\s*(\w+)/g)].map((m) => m[1])];
  const pins = parsePins(files, defines), all = files.map((f) => f.text).join('\n');
  // Inputs that can only measure, such as A6 and A7 of the Nano, are in no table of digital pins.
  const analog = Number([...all.matchAll(/^\s*#\s*define\s+NUM_ANALOG_INPUTS\s+\(?(\d+)/gm)].at(-1)?.[1] ?? 0);
  if (pins.length && /^atmega/i.test(mcu)) for (const m of all.matchAll(/^\s*#\s*define\s+PIN_A(\d+)\s+\(?(\d+)/gm)) if (Number(m[1]) < analog && !pins.some((x) => x.id === m[2] || x.names.includes('A' + m[1]))) pins.push({ id: m[2], chip: 'ADC' + m[1], names: ['A' + m[1]], functions: ['ADC'] });
  const sources: { name: string; text: string }[] = [];
  const walk = (d: string, deep: number) => {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const f = path.join(d, e.name);
      if (e.isDirectory()) { if (deep < 5 && !['tests', 'node_modules', '.git', 'build'].includes(e.name)) walk(f, deep + 1); } else if (/\.(ino|h|hpp|c|cpp)$/i.test(e.name) && e.name !== 'pinmira_test.h') sources.push({ name: f, text: fs.readFileSync(f, 'utf8') });
    }
  };
  if (sketch && fs.existsSync(sketch)) walk(sketch, 0);
  return { pins, uses: findUses(sources, pins) };
}
