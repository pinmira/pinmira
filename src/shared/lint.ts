// Checks for mistakes that are typical on microcontrollers and that a C++ compiler does
// not report. Each rule must be quiet unless it is sure, so all of them work on code with
// comments and strings blanked out.
export type LintCode = 'isr-delay' | 'isr-serial' | 'isr-volatile' | 'millis-type' | 'millis-overflow' | 'string-loop';
export interface Lint { code: LintCode; file: string; line: number; column: number; name: string }

/** Blanks comments and string contents but keeps every position. */
export function blank(s: string): string {
  return s.replace(/\/\/[^\n]*|\/\*[\s\S]*?\*\/|"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'/g, (m) => m.replace(/[^\n]/g, ' '));
}
function body(s: string, open: number): [number, number] {
  let depth = 0;
  for (let i = open; i < s.length; i++) { if (s[i] === '{') depth++; else if (s[i] === '}' && --depth === 0) return [open + 1, i]; }
  return [open + 1, s.length];
}

export function lint(files: { file: string; text: string }[]): Lint[] {
  const src = files.map((f) => ({ file: f.file, s: blank(f.text) })), out: Lint[] = [];
  const add = (code: LintCode, f: { file: string; s: string }, at: number, name: string) => {
    const before = f.s.slice(0, at), line = before.split('\n').length;
    if (!out.some((x) => x.code === code && x.file === f.file && x.line === line && x.name === name)) out.push({ code, file: f.file, line, column: at - before.lastIndexOf('\n'), name });
  };
  const functions = new Map<string, { f: { file: string; s: string }; from: number; to: number }>();
  for (const f of src) for (const m of f.s.matchAll(/\b([A-Za-z_]\w*)\s*\([^;{}()]*\)\s*(?:const\s*)?\{/g)) {
    if (/^(if|for|while|switch|catch|ISR)$/.test(m[1])) continue;
    const [from, to] = body(f.s, m.index + m[0].length - 1);
    functions.set(m[1], { f, from, to });
  }
  // Interrupt routines: ISR(...) blocks and functions given to attachInterrupt.
  const isrs: { f: { file: string; s: string }; from: number; to: number }[] = [];
  for (const f of src) {
    for (const m of f.s.matchAll(/\bISR\s*\([^)]*\)\s*\{/g)) { const [from, to] = body(f.s, m.index + m[0].length - 1); isrs.push({ f, from, to }); }
    for (const m of f.s.matchAll(/\battachInterrupt\s*\((?:[^;()]|\([^()]*\))*?,\s*([A-Za-z_]\w*)\s*,/g)) { const x = functions.get(m[1]); if (x && !isrs.includes(x)) isrs.push(x); }
  }
  // Globals: declarations at brace depth zero.
  const globals = new Map<string, { volatile: boolean; f: { file: string; s: string }; at: number }>();
  for (const f of src) {
    let depth = 0, start = 0;
    for (let i = 0; i < f.s.length; i++) {
      const c = f.s[i];
      if (c === '{') depth++; else if (c === '}') { depth--; start = i + 1; }
      else if (c === ';' && depth === 0) {
        const d = f.s.slice(start, i), m = /^\s*((?:static\s+|volatile\s+|const\s+|unsigned\s+|signed\s+|long\s+|short\s+)*(?:int|long|short|char|byte|bool|boolean|float|double|word|size_t|u?int(?:8|16|32|64)_t|unsigned)\s+(?:volatile\s+)?)([A-Za-z_]\w*)\s*(?:=[^(){}]*|\[[^\]]*\][^(){}]*)?$/.exec(d);
        if (m && !/\bconst\b/.test(m[1])) globals.set(m[2], { volatile: /\bvolatile\b/.test(m[1]), f, at: start + d.lastIndexOf(m[2], m[1].length + d.length - d.trimStart().length + m[2].length) });
        start = i + 1;
      } else if (c === '\n' && depth === 0 && /^\s*#/.test(f.s.slice(start, i))) start = i + 1;
    }
  }
  for (const r of isrs) {
    const t = r.f.s.slice(r.from, r.to);
    for (const m of t.matchAll(/\b(delay|delayMicroseconds)\s*\(/g)) if (m[1] === 'delay') add('isr-delay', r.f, r.from + m.index, m[1]);
    for (const m of t.matchAll(/\b(Serial\d?)\s*\.\s*(print|println|write|printf|read|flush)\s*\(/g)) add('isr-serial', r.f, r.from + m.index, m[1]);
    for (const [name, g] of globals) {
      if (g.volatile || !new RegExp(`(?:\\b${name}\\s*(?:\\[[^\\]]*\\]\\s*)?(?:[-+*/%&|^]|<<|>>)?=(?!=)|\\b${name}\\s*(?:\\+\\+|--)|(?:\\+\\+|--)\\s*${name}\\b)`).test(t) || new RegExp(`\\b(?:int|long|char|byte|bool|float|double|auto|u?int\\d+_t)\\s+${name}\\b`).test(t)) continue;
      const elsewhere = src.some((f) => [...f.s.matchAll(new RegExp(`\\b${name}\\b`, 'g'))].some((m) => !(f === g.f && Math.abs(m.index - g.at) < 2) && !isrs.some((q) => q.f === f && m.index >= q.from && m.index < q.to)));
      if (elsewhere) add('isr-volatile', g.f, g.at, name);
    }
  }
  for (const f of src) {
    // millis() needs 32 unsigned bits: a 16-bit variable wraps after about a minute.
    for (const m of f.s.matchAll(/\b(?:int|short|word|u?int16_t|u?int8_t|byte|float|unsigned\s+int)\s+([A-Za-z_]\w*)\s*=\s*(?:millis|micros)\s*\(\s*\)\s*[;,]/g)) add('millis-type', f, m.index, m[1]);
    for (const m of f.s.matchAll(/\b(?:millis|micros)\s*\(\s*\)\s*>=?\s*([A-Za-z_]\w*)\s*\+/g)) add('millis-overflow', f, m.index, m[1]);
    const loop = functions.get('loop');
    if (loop?.f === f) for (const m of f.s.slice(loop.from, loop.to).matchAll(/\b([A-Za-z_]\w*)\s*\+=/g)) if (new RegExp(`\\bString\\s+${m[1]}\\b`).test(f.s)) add('string-loop', f, loop.from + m.index, m[1]);
  }
  return out;
}
