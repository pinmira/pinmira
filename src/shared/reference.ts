// The command reference: one short page per command, in both languages (see resources/reference/FORMAT.md).
export interface Entry { name: string; group: string; about: string; use: string[]; params: string[][]; gives: string; code: string; traps: string[]; boards: string; see: string[]; lesson: string; /** Belongs to MicroPython. */ python?: boolean }
/** Commands of the two languages may have the same name. */
export const keyOf = (e: Pick<Entry, 'name' | 'python'>) => (e.python ? 'py ' : '') + e.name;
export function parseReference(file: string, source: string, lang: 'tr' | 'en'): Entry[] {
  const text = source.replace(/\r\n/g, '\n').replace(/«([^¦»]*)¦([^»]*)»/g, (_m, tr: string, en: string) => (lang === 'tr' ? tr : en));
  if (/[«»¦]/.test(text)) throw new Error(`${file}: broken translation mark`);
  const cut = text.indexOf('\n---\n'), group = /^group: *(.+)$/m.exec(text.slice(0, cut))?.[1] ?? ''; if (cut < 0 || !group) throw new Error(`${file}: head`);
  const python = /^lang: *python$/m.test(text.slice(0, cut)); const out: Entry[] = [], lines = text.slice(cut + 5).split('\n'); let e: Entry | undefined;
  while (lines.length) {
    const l = lines.shift()!;
    if (!l.trim()) continue;
    if (l.startsWith('# ')) { e = { name: l.slice(2).trim(), group, about: '', use: [], params: [], gives: '', code: '', traps: [], boards: '', see: [], lesson: '', ...(python ? { python } : {}) }; out.push(e); continue; }
    if (!e) throw new Error(`${file}: text before the first entry`);
    if (l === 'code:') { const c: string[] = []; while (lines.length && lines[0] !== ':end') c.push(lines.shift()!); if (!lines.length) throw new Error(`${file}: ${e.name}: ":end" is missing`); lines.shift(); e.code = c.join('\n') + '\n'; continue; }
    const m = /^(use|param|gives|trap|boards|see|lesson): *(.*)$/.exec(l);
    if (!m) { if (e.use.length || e.params.length) throw new Error(`${file}: ${e.name}: "${l}"`); e.about += (e.about ? ' ' : '') + l.trim(); continue; }
    if (m[1] === 'use') e.use.push(m[2]); else if (m[1] === 'param') { const i = m[2].indexOf(' = '); if (i < 0) throw new Error(`${file}: ${e.name}: param`); e.params.push([m[2].slice(0, i), m[2].slice(i + 3)]); } else if (m[1] === 'trap') e.traps.push(m[2]); else if (m[1] === 'see') e.see = m[2].split(/\s+/).filter(Boolean); else e[m[1] as 'gives'] = m[2];
  }
  return out;
}
/** The board an example is written for. Only those for the Uno can run on the simulated board. */
export const boardOf = (c: string): string => (/Keyboard\.h|Mouse\.h/.test(c) ? 'leonardo' : /ESP8266|analogWriteFreq\(|analogWriteRange|wdtFeed/.test(c) ? 'esp8266' : /<WiFi\.h>|ledc[A-Z]|analogReadMilliVolts|analogSet|analogWriteFrequency|analogWriteResolution|analogReadResolution|Preferences|Serial\.printf|IRAM_ATTR|\bESP\.|esp_|touchRead|dacWrite|LoopWDT|EEPROM\.(begin|commit)|HTTPClient|setPins|INPUT_PULLDOWN|OPEN_DRAIN|hw_timer|xTask|analogReadTemp/.test(c) ? 'esp32' : 'uno');
/** The entry for a word in the code, seen with what stands before it: `Serial.print`, `text.length`, or `door.write` after `Servo door;`. */
export function lookUp(list: Entry[], word: string, before = '', source = ''): Entry | undefined {
  list = list.filter((e) => !e.python);
  const object = /([A-Za-z_]\w*)\s*(?:\.|->)\s*$/.exec(before)?.[1], find = (n: string) => list.find((e) => e.name === n);
  if (!object) return find(word);
  const type = new RegExp(`\\b([A-Z]\\w*)\\s*[&*]?\\s*\\b${object}\\b\\s*[;=(,\\[{)]`).exec(source)?.[1];
  return find(`${object.replace(/^Serial\d$/, 'Serial')}.${word}`) ?? (type ? find(`${type}.${word}`) ?? (/Serial|Client$|^HTTP/.test(type) ? find(`Serial.${word}`) ?? find(`Stream.${word}`) : undefined) : find(`String.${word}`));
}
/** A method that only one kind of thing has, such as `split` or `append`, is known without the kind. */
const only = (l: Entry[]) => (l.length === 1 ? l[0] : undefined);
/** The same for MicroPython: `led.value` after `led = Pin(...)`, `time.sleep_ms`, `Pin`. */
export function lookUpPython(list: Entry[], word: string, before = '', source = ''): Entry | undefined {
  const object = /([A-Za-z_]\w*)\s*\.\s*$/.exec(before)?.[1], own = list.filter((e) => e.python), find = (n: string) => own.find((e) => e.name === n);
  if (!object) return find(word) ?? own.find((e) => e.name.endsWith('.' + word) && new RegExp(`from\\s+${e.name.split('.')[0]}\\s+import\\b[^\\n]*\\b${word}\\b`).test(source));
  const type = new RegExp(`^\\s*${object}\\s*=\\s*(?:\\w+\\.)?([A-Z]\\w*)\\s*\\(`, 'm').exec(source)?.[1] ?? new RegExp(`\\bself\\.${object}\\s*=\\s*(?:\\w+\\.)?([A-Z]\\w*)\\s*\\(`).exec(source)?.[1];
  return find(`${object}.${word}`) ?? (type ? find(`${type}.${word}`) : undefined) ?? find(word === word.toUpperCase() || /^[A-Z]/.test(word) ? word : '') ?? only(own.filter((e) => e.name.endsWith('.' + word)));
}
