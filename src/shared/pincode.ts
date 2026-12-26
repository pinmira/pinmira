// Turns a click in the pin map into code: a name for the pin and the line that prepares it.
import { blank } from './lint';

export type Role = 'out' | 'button' | 'in' | 'analog' | 'pwm';
export interface PinCode { text: string; /** Line of the name, from 1. */ line: number; /** How the pin is used from now on. */ use: string }
/** Pins that cannot drive anything: GPIO 34 to 39 of the first ESP32 have no output and no pull-up, A6 and A7 of the small AVR boards only measure. */
export function limited(pin: { id: string; names: string[] }, mcu: string): Role[] | undefined {
  if (mcu === 'esp32' && Number(pin.id) >= 34 && Number(pin.id) <= 39) return ['in', 'analog'];
  if (/^atmega(168|328)/.test(mcu) && pin.names.some((n) => /^A[67]$/.test(n))) return ['analog'];
  return undefined;
}
const NAMES: Record<Role, [string, string]> = { out: ['LED_PIN', 'led'], button: ['BUTTON_PIN', 'button'], in: ['SENSOR_PIN', 'sensor'], analog: ['KNOB_PIN', 'knob'], pwm: ['LAMP_PIN', 'lamp'] };
const KEYWORDS = /^(alignas|and|asm|auto|bool|break|byte|case|catch|char|class|const|continue|default|delete|do|double|else|enum|extern|False|false|finally|float|for|from|if|import|in|int|is|lambda|long|new|None|not|or|pass|private|public|return|short|signed|sizeof|static|struct|switch|this|True|true|try|typedef|union|unsigned|using|virtual|void|volatile|while|with|yield|def|del|elif|global|raise|setup|loop)$/;
/** Python: comments and texts become spaces, line by line. */
const blankPy = (s: string) => s.replace(/("""|''')[\s\S]*?\1|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|#[^\n]*/g, (m) => m.replace(/[^\n]/g, ' '));
const has = (code: string, name: string) => new RegExp(`(^|[^\\w])${name}([^\\w]|$)`).test(code);
export function goodName(text: string, name: string, python: boolean): boolean { return /^[A-Za-z_]\w*$/.test(name) && !KEYWORDS.test(name) && !has(python ? blankPy(text) : blank(text), name); }
export function freeName(text: string, role: Role, python: boolean): string { const n = NAMES[role][python ? 1 : 0]; for (let i = 1; ; i++) { const x = i === 1 ? n : n + i; if (goodName(text, x, python)) return x; } }

export function addPin(text: string, o: { pin: string; name: string; role: Role; python: boolean }): PinCode { return o.python ? python(text, o) : cpp(text, o); }
const put = (lines: string[], at: number, ...what: string[]) => { lines.splice(at, 0, ...what); };

function cpp(text: string, { pin, name, role }: { pin: string; name: string; role: Role }): PinCode {
  const mode = { out: 'OUTPUT', pwm: 'OUTPUT', button: 'INPUT_PULLUP', in: 'INPUT', analog: '' }[role], use = { out: `digitalWrite(${name}, HIGH);`, pwm: `analogWrite(${name}, 128);`, button: `if (digitalRead(${name}) == LOW) { }`, in: `int value = digitalRead(${name});`, analog: `int value = analogRead(${name});` }[role];
  const head = `const int ${name} = ${pin};`, setup = (code: string) => /\bvoid\s+setup\s*\(\s*(?:void)?\s*\)\s*\{/.exec(code);
  let s = text;
  if (mode) {
    const m = setup(blank(s)), call = `pinMode(${name}, ${mode});`;
    if (m) { const at = m.index + m[0].length, rest = /^[ \t]*(\r?\n)?/.exec(s.slice(at))!; s = rest[1] ? `${s.slice(0, at)}\n  ${call}${s.slice(at + rest[0].length - rest[1].length)}` : `${s.slice(0, at)}\n  ${call}\n${/^\s*\}/.test(s.slice(at)) ? '' : '  '}${s.slice(at + rest[0].length)}`; }
    else s = `${s.trimEnd()}${s.trim() ? '\n\n' : ''}void setup() {\n  ${call}\n}\n`;
  }
  // The name goes below the names that are there, else below the includes, else below the first comment.
  const lines = s.split('\n'), code = blank(s).split('\n'); let depth = 0, after = 0, first = lines.length;
  for (let i = 0; i < code.length; i++) {
    if (!depth && /\{/.test(code[i]) && /\)\s*(?:const\s*)?\{/.test(code[i])) { first = i; break; }
    if (!depth && /^\s*(#\s*(include|define|endif|pragma)|(static\s+)?const(expr)?\s+(int|byte|uint8_t|unsigned)\b.*;)/.test(code[i])) after = i + 1;
    depth += (code[i].match(/\{/g) ?? []).length - (code[i].match(/\}/g) ?? []).length;
  }
  if (!after) while (after < first && lines[after].trim() && !code[after].trim()) after++;
  const above = lines[after - 1] ?? '', gap = after > 0 && !/^\s*(static\s+)?const/.test(above) && above.trim() !== '';
  put(lines, after, ...(gap ? [''] : []), head, ...((lines[after] ?? '').trim() && !/^\s*(static\s+)?const/.test(lines[after]) ? [''] : []));
  return { text: lines.join('\n'), line: after + (gap ? 2 : 1), use };
}

function python(text: string, { pin, name, role }: { pin: string; name: string; role: Role }): PinCode {
  const p = /^\d+$/.test(pin) ? pin : `"${pin}"`, make = { out: `Pin(${p}, Pin.OUT)`, button: `Pin(${p}, Pin.IN, Pin.PULL_UP)`, in: `Pin(${p}, Pin.IN)`, analog: `ADC(Pin(${p}))`, pwm: `PWM(Pin(${p}), freq=1000)` }[role], use = { out: `${name}.on()`, button: `if ${name}.value() == 0:`, in: `${name}.value()`, analog: `${name}.read_u16()`, pwm: `${name}.duty_u16(32768)` }[role];
  const need = role === 'analog' ? ['ADC', 'Pin'] : role === 'pwm' ? ['PWM', 'Pin'] : ['Pin'], lines = text.split('\n'), code = () => blankPy(lines.join('\n')).split('\n');
  let at = code().findIndex((l) => /^from\s+machine\s+import\s+(?!\*)[\w ,]+$/.test(l.trimEnd()) && !/^\s/.test(l));
  if (at >= 0) { const m = /^(from\s+machine\s+import\s+)([\w ,]+?)(\s*(?:#.*)?)$/.exec(lines[at].replace(/\r$/, '')), have = m ? m[2].split(',').map((x) => x.trim()) : [], more = need.filter((x) => !have.includes(x)); if (m && more.length) lines[at] = m[1] + [...have, ...more].join(', ') + m[3]; }
  else if (!code().some((l) => /^from\s+machine\s+import\s+\*/.test(l))) { let i = 0; const c = code(); while (i < lines.length && !c[i].trim() && lines[i].trim()) i++; put(lines, i, `from machine import ${need.sort().join(', ')}`); }
  const c = code(); let last = -1; for (let i = 0; i < c.length; i++) { if (/^(import|from)\s/.test(c[i]) || /^\w+\s*=\s*(Pin|ADC|PWM)\(/.test(c[i])) last = i; else if (/^(def|class|while|for|if|with|try)\b/.test(c[i])) break; }
  const gap = /^(import|from)\s/.test(c[last] ?? ''), next = (lines[last + 1] ?? '').trim();
  if (gap && !next && last + 1 < lines.length - 1) { put(lines, last + 2, `${name} = ${make}`, ...((lines[last + 2] ?? '').trim() ? [''] : [])); return { text: lines.join('\n'), line: last + 3, use }; }
  put(lines, last + 1, ...(gap ? [''] : []), `${name} = ${make}`, ...(next && !/^\w+\s*=\s*(Pin|ADC|PWM)\(/.test(next) ? [''] : [])); return { text: lines.join('\n'), line: last + (gap ? 3 : 2), use };
}
/** The selected lines without the space they have in common, so a part of a function can run on its own. */
export function dedent(s: string): string { const l = s.replace(/\r/g, '').split('\n'), n = Math.min(...l.filter((x) => x.trim()).map((x) => /^[ \t]*/.exec(x)![0].length)); return l.map((x) => x.slice(Number.isFinite(n) ? n : 0)).join('\n').replace(/\s+$/, '') + '\n'; }
