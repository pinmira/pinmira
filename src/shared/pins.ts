// Pin data read from the installed board package. Pure functions, so they can be tested alone.
export interface Pin { id: string; chip: string; names: string[]; functions: string[] }
export interface PinUse { pin: string; file: string; line: number; as: string }

const strip = (s: string) => s.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/.*$/gm, '');
const splitArray = (body: string) => body.split(',').map((x) => x.trim()).filter(Boolean);

/** Evaluates #if / #ifdef blocks, so only the branch for this chip is read. Unknown names count as 0. */
export function preprocess(source: string, defines: Iterable<string> = []): string {
  const macros = new Map<string, string>([...defines].map((d) => [d.toLowerCase(), '1']));
  const text = source.replace(/\/\*[\s\S]*?\*\//g, (c) => c.replace(/[^\n]/g, ' ')).replace(/\\\r?\n/g, ' ');
  const evaluate = (e: string): boolean => {
    const s = e.replace(/\/\/.*$/, '').replace(/defined\s*\(?\s*(\w+)\s*\)?/g, (_m, n: string) => (macros.has(n.toLowerCase()) ? ' 1 ' : ' 0 '));
    const tok = s.match(/\|\||&&|[=!<>]=|[!<>()+-]|\w+/g) ?? [];
    let i = 0;
    const atom = (): number => {
      const t = tok[i++];
      if (t === '!') return atom() ? 0 : 1;
      if (t === '-') return -atom();
      if (t === '(') { const v = or(); i++; return v; }
      if (t === undefined) return 0;
      if (/^\d/.test(t)) return Number(t.replace(/[ul]+$/i, '')) || 0;
      const v = macros.get(t.toLowerCase());
      return v !== undefined ? Number(v.replace(/[ul]+$/i, '')) || 0 : 0;
    };
    const sum = () => { let a = atom(); while (tok[i] === '+' || tok[i] === '-') a = tok[i++] === '+' ? a + atom() : a - atom(); return a; };
    const compare = (): number => { let a = sum(); while (/^([=!<>]=|[<>])$/.test(tok[i] ?? '')) { const o = tok[i++], b = sum(); a = Number(o === '==' ? a === b : o === '!=' ? a !== b : o === '<' ? a < b : o === '>' ? a > b : o === '<=' ? a <= b : a >= b); } return a; };
    const and = (): number => { let a = compare(); while (tok[i] === '&&') { i++; const b = compare(); a = a && b ? 1 : 0; } return a; };
    const or = (): number => { let a = and(); while (tok[i] === '||') { i++; const b = and(); a = a || b ? 1 : 0; } return a; };
    return !!or();
  };
  const stack: { on: boolean; done: boolean; outer: boolean }[] = [];
  const active = () => stack.every((x) => x.on);
  return text.split(/\r?\n/).map((l) => {
    const m = /^\s*#\s*(ifdef|ifndef|if|elif|else|endif|define|undef)\b\s*(.*)$/.exec(l);
    if (!m) return active() ? l : '';
    const [, d, rest] = m, name = (/^\w+/.exec(rest)?.[0] ?? '').toLowerCase();
    if (d === 'ifdef' || d === 'ifndef' || d === 'if') { const v = active() && (d === 'if' ? evaluate(rest) : macros.has(name) === (d === 'ifdef')); stack.push({ on: v, done: v, outer: true }); return ''; }
    const top = stack[stack.length - 1];
    if (d === 'elif' && top) { top.on = !top.done && evaluate(rest); top.done ||= top.on; return ''; }
    if (d === 'else' && top) { top.on = !top.done; top.done = true; return ''; }
    if (d === 'endif') { stack.pop(); return ''; }
    if (!active()) return '';
    if (d === 'define') macros.set(name, rest.slice(name.length).trim() || '1');
    if (d === 'undef') macros.delete(name);
    return l;
  }).join('\n');
}

/** Names of numeric constants: `#define X 5`, `static const uint8_t X = Y;`, `constexpr int X = 5;` */
export function constants(source: string): Map<string, number> {
  const raw = new Map<string, string>();
  const s = strip(source);
  for (const m of s.matchAll(/^[ \t]*#[ \t]*define[ \t]+(\w+)[ \t]+\(?[ \t]*(\w+)[ \t]*\)?[ \t]*$/gm)) if (!raw.has(m[1])) raw.set(m[1], m[2]);
  for (const m of s.matchAll(/\b(?:static\s+)?(?:const|constexpr)\s+(?:static\s+)?(?:u?int(?:8|16|32)?_t|int|byte|unsigned(?:\s+(?:int|char))?|pin_size_t)\s+(\w+)\s*=\s*\(?\s*(\w+)\s*\)?\s*;/g)) if (!raw.has(m[1])) raw.set(m[1], m[2]);
  const out = new Map<string, number>();
  const value = (v: string, depth = 0): number | undefined => {
    if (/^(0x[0-9a-f]+|\d+)[ul]*$/i.test(v)) return Number(v.replace(/[ul]+$/i, ''));
    const next = raw.get(v);
    return next !== undefined && depth < 12 ? value(next, depth + 1) : undefined;
  };
  for (const [k, v] of raw) { const n = value(v); if (n !== undefined) out.set(k, n); }
  return out;
}

const PIN_NAME = /^(PIN_\w+|LED_BUILTIN\w*|(?:SDA|SCL|SS|SCK|MOSI|MISO|TX|RX|COPI|CIPO|CS|CTS|RTS|T|DAC|A|D|G|GPIO)\d*|(?:SPI|WIRE|I2C|UART|SERIAL)\w*_?(?:SDA|SCL|MISO|MOSI|SCK|SS|TX|RX)\w*)$/;
const NOT_PIN = /^PIN_\w*(COUNT|NUM|MASK|STATUS|ATTR|INTERRUPT)/;

/** AVR cores: chip pin and PWM tables from pins_arduino.h. */
function avrTables(source: string): { chip: string; pwm: boolean }[] {
  const s = strip(source);
  const table = (name: string) => { const m = new RegExp(name + '\\s*\\[\\s*\\][^=]*=\\s*\\{([^}]*)\\}').exec(s); return m ? splitArray(m[1].replace(/^\s*#.*$/gm, '')) : []; };
  const ports = table('digital_pin_to_port_PGM'), masks = table('digital_pin_to_bit_mask_PGM'), timers = table('digital_pin_to_timer_PGM');
  return ports.map((p, i) => ({
    chip: /^P[A-L]$/.test(p) ? p + (/_BV\s*\(\s*(?:P\w)?(\d)/.exec(masks[i] ?? '')?.[1] ?? /<<\s*(\d)/.exec(masks[i] ?? '')?.[1] ?? '') : '',
    pwm: !!timers[i] && timers[i] !== 'NOT_ON_TIMER',
  }));
}

/** STM32 cores: functions of every chip pin from PeripheralPins.c. */
function stmFunctions(source: string): Map<string, Set<string>> {
  const out = new Map<string, Set<string>>();
  let kind = '';
  for (const l of source.split(/\r?\n/)) {
    const h = /PinMap\s+PinMap_(\w+)\s*\[\]/.exec(l);
    if (h) { kind = h[1]; continue; }
    const m = /^\s*\{\s*(P[A-Z]_\d+)\w*\s*,\s*(\w+)\s*,.*?\}\s*,?\s*(?:\/\/\s*(\S+))?/.exec(l);
    if (!kind || !m) continue;
    const name = m[1].replace('_', '');
    if (!out.has(name)) out.set(name, new Set());
    out.get(name)!.add(m[3] ?? `${m[2]}_${kind.replace(/^(UART|I2C|SPI|CAN|USB|ETH|QUADSPI)_/, '')}`);
  }
  return out;
}

export function parsePins(files: { name: string; text: string }[], defines: Iterable<string> = []): Pin[] {
  const headers = files.filter((f) => /\.h$/i.test(f.name)).map((f) => preprocess(f.text, ['ARDUINO_MAIN', ...defines])).join('\n');
  const all = constants(headers);
  const pins = new Map<string, Pin>();
  const get = (id: string) => { let p = pins.get(id); if (!p) pins.set(id, (p = { id, chip: '', names: [], functions: [] })); return p; };

  const peripheral = files.find((f) => /PeripheralPins\w*\.c$/i.test(f.name));
  if (peripheral) { // STM32: the chip pin name is the pin.
    const fn = stmFunctions(peripheral.text);
    for (const m of headers.matchAll(/^\s*#define\s+(P[A-Z]\d+)\s+(\d+|PIN_A\d+)\s*$/gm)) { const p = get(m[1]); p.chip = m[1]; p.functions = [...(fn.get(m[1]) ?? [])]; if (/^PIN_A/.test(m[2])) p.names.push(m[2].slice(4)); else p.names.push('D' + m[2]); }
    for (const m of headers.matchAll(/^\s*#define\s+(LED_\w+|PIN_\w+|USER_BTN)\s+(P[A-Z]\d+)\s*$/gm)) if (pins.has(m[2])) get(m[2]).names.push(m[1]);
    return [...pins.values()].filter((p) => p.functions.length || p.names.length).sort((a, b) => a.id.localeCompare(b.id, 'en', { numeric: true }));
  }
  for (const [name, n] of all) if (PIN_NAME.test(name) && !NOT_PIN.test(name) && n < 128) get(String(n)).names.push(name);
  const table = avrTables(headers);
  table.forEach((t, i) => { const p = get(String(i)); p.chip = t.chip; if (t.pwm) p.functions.push('PWM'); });
  const list = [...pins.values()].filter((p) => !table.length || Number(p.id) < table.length);
  for (const p of list) {
    // PIN_A0 and A0 mean the same; keep the short one.
    p.names = [...new Set(p.names)].filter((n) => !(n.startsWith('PIN_') && (p.names.includes(n.slice(4)) || /^PIN_(WIRE|SPI)_/.test(n) && p.names.some((x) => x === n.split('_')[2]))));
    for (const n of p.names) { const k = kindOf(n); if (k && !p.functions.includes(k)) p.functions.push(k); }
  }
  return list.sort((a, b) => Number(a.id) - Number(b.id));
}

export function kindOf(name: string): string {
  if (/PWM|TIM/.test(name)) return 'PWM';
  if (/SDA|SCL/.test(name)) return 'I2C';
  if (/MISO|MOSI|SCK|COPI|CIPO|SCLK|NSS|SSEL|(^|_)(SS|CS)\d*$/.test(name)) return 'SPI';
  if (/(^|_)(TX|RX|CTS|RTS)D?\d*$/.test(name)) return 'UART';
  if (/^LED|_LED/.test(name)) return 'LED';
  if (/^A\d+$|^PIN_A\d+$|ADC/.test(name)) return 'ADC';
  if (/DAC/.test(name)) return 'DAC';
  if (/CAN/.test(name)) return 'CAN';
  if (/USB/.test(name)) return 'USB';
  return '';
}

const PIN_CALL = /\b(pinMode|digitalWrite|digitalRead|analogRead|analogWrite|tone|attachInterrupt|pulseIn|ledcAttach)\s*\(\s*(?:digitalPinToInterrupt\s*\(\s*)?([A-Za-z_]\w*|\d+)/g;
/** Finds which pins the project uses, following simple constants in the source files. */
export function findUses(sources: { name: string; text: string }[], pins: Pin[]): PinUse[] {
  const own = constants(sources.map((s) => s.text).join('\n'));
  const aliases = new Map<string, string>();
  for (const s of sources) for (const m of strip(s.text).matchAll(/(?:#\s*define\s+(\w+)\s+|\b(?:const|constexpr)\s+(?:\w+\s+)*?(\w+)\s*=\s*)\(?([A-Za-z_]\w*)\)?/g)) aliases.set(m[1] ?? m[2], m[3]);
  const byName = new Map<string, string>();
  for (const p of pins) { byName.set(p.id, p.id); for (const n of p.names) if (!byName.has(n)) byName.set(n, p.id); }
  const resolve = (x: string, depth = 0): string | undefined => byName.get(x) ?? (own.has(x) ? byName.get(String(own.get(x))) : aliases.has(x) && depth < 8 ? resolve(aliases.get(x)!, depth + 1) : undefined);
  const uses: PinUse[] = [], seen = new Set<string>();
  const add = (pin: string | undefined, file: string, line: number, as: string) => { const k = `${pin}|${as}`; if (pin !== undefined && !seen.has(k)) { seen.add(k); uses.push({ pin, file, line, as }); } };
  for (const s of sources) {
    const text = s.text.replace(/\/\*[\s\S]*?\*\//g, (c) => c.replace(/[^\n]/g, ' ')).replace(/\/\/.*$/gm, '');
    text.split(/\r?\n/).forEach((l, i) => {
      for (const m of l.matchAll(PIN_CALL)) {
        // analogRead(0) means A0 on classic boards.
        const n = m[1] !== 'analogRead' ? '' : /^\d+$/.test(m[2]) ? m[2] : own.has(m[2]) ? String(own.get(m[2])) : '';
        const id = /^\d+$/.test(n) && byName.has('A' + n) ? byName.get('A' + n) : resolve(m[2]);
        add(id, s.name, i + 1, m[1]);
      }
      const bus: [RegExp, string, RegExp][] = [[/\bWire\.begin\s*\(\s*\)/, 'I2C (Wire)', /^(SDA|SCL|PIN_WIRE_\w+|PIN_WIRE0_\w+)$/], [/\bSPI\.begin\s*\(/, 'SPI', /^(MOSI|MISO|SCK|PIN_SPI_(MOSI|MISO|SCK)|PIN_SPI0_(MOSI|MISO|SCK))$/], [/\bSerial1\.begin\s*\(/, 'Serial1', /^(PIN_SERIAL1_\w+|TX1|RX1)$/]];
      for (const [re, as, names] of bus) if (re.test(l)) for (const p of pins) if (p.names.some((n) => names.test(n))) add(p.id, s.name, i + 1, as);
    });
  }
  return uses;
}

/** A pin that a bus uses and that the code also drives directly is most likely a mistake. */
export function conflicts(uses: PinUse[]): Map<string, PinUse[]> {
  const out = new Map<string, PinUse[]>();
  for (const [pin, list] of Map.groupBy(uses, (u) => u.pin)) {
    const buses = new Set(list.map((u) => u.as).filter((a) => /I2C|SPI|Serial/.test(a)));
    if (buses.size > 1 || (buses.size && list.some((u) => /Write|pinMode|tone/.test(u.as)))) out.set(pin, list);
  }
  return out;
}
