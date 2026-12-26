// The course. One file per lesson holds both languages: «Türkçe¦English». The head describes the
// lesson; the text below it uses a small part of Markdown and a few blocks (see resources/lessons/FORMAT.md).
export const TRACKS = ['start', 'language', 'electronics', 'time', 'talk', 'inside', 'signals', 'control', 'rtos', 'connected', 'families', 'professional', 'projects', 'python'] as const;
export type Block =
  | { type: 'h' | 'p' | 'note' | 'warn' | 'task'; text: string } | { type: 'list'; items: string[]; ordered: boolean } | { type: 'code'; text: string } | { type: 'svg'; text: string }
  | { type: 'math'; text: string } | { type: 'deep'; title: string; blocks: Block[] } | { type: 'sources'; items: { text: string; url: string }[] }
  | { type: 'table'; rows: string[][] } | { type: 'run'; code: string; inputs: string[]; /** MicroPython on the simulated Pico instead of C++ on the Uno. */ python?: boolean } | { type: 'quiz'; question: string; options: { text: string; right: boolean; why: string }[] };
export interface Lesson { id: string; track: string; title: string; goal: string; minutes: number; words: string[][]; blocks: Block[] }

export function parseLesson(id: string, source: string, lang: 'tr' | 'en'): Lesson {
  // In the list of words ";" and "=" separate entries, but not inside a translation.
  const safe = source.replace(/\r\n/g, '\n').replace(/^words:.*$/m, (l) => l.replace(/«[^»]*»/g, (m) => m.replace(/;/g, '\u0001').replace(/=/g, '\u0002'))), clear = (s: string) => s.replace(/\u0001/g, ';').replace(/\u0002/g, '=').trim();
  const text = safe.replace(/«([^¦»]*)¦([^»]*)»/g, (_m, tr: string, en: string) => (lang === 'tr' ? tr : en));
  if (/[«»¦]/.test(text)) throw new Error(`${id}: broken translation mark`);
  const cut = text.indexOf('\n---\n'), head = Object.fromEntries(text.slice(0, cut).split('\n').filter(Boolean).map((l) => { const i = l.indexOf(':'); return [l.slice(0, i), l.slice(i + 1).trim()]; })), all = text.slice(cut + 5).split('\n');
  return { id, track: head.track, title: head.title, goal: head.goal, minutes: Number(head.minutes) || 5, words: (head.words ?? '').split(';').map((w) => w.split('=').map(clear)).filter((w) => w.length === 2), blocks: parseBlocks(id, all) };
}
function parseBlocks(id: string, lines: string[]): Block[] {
  const blocks: Block[] = [];
  const until = (end: string) => { const out: string[] = []; while (lines.length && lines[0] !== end) out.push(lines.shift()!); if (!lines.length) throw new Error(`${id}: "${end}" is missing`); lines.shift(); return out; };
  while (lines.length) {
    const l = lines.shift()!;
    if (!l.trim()) continue;
    if (l.startsWith('## ')) blocks.push({ type: 'h', text: l.slice(3) });
    else if (l === '```') blocks.push({ type: 'code', text: until('```').join('\n') });
    else if (l.startsWith(':::run')) blocks.push({ type: 'run', code: until(':::').join('\n') + '\n', inputs: l.slice(6).trim().split(/\s+/).filter(Boolean) });
    else if (/^:::py( |$)/.test(l)) blocks.push({ type: 'run', python: true, code: until(':::').join('\n') + '\n', inputs: l.slice(5).trim().split(/\s+/).filter(Boolean) });
    else if (l.startsWith(':::deep')) blocks.push({ type: 'deep', title: l.slice(8).trim(), blocks: parseBlocks(id, until(':::end')) }); // Holds other blocks, so it has an end of its own.
    else if (l === ':::math') blocks.push({ type: 'math', text: until(':::').join('\n') });
    else if (l === ':::sources') blocks.push({ type: 'sources', items: until(':::').filter(Boolean).map((x) => { const m = /^- (.+) <(https:\/\/[^>]+)>$/.exec(x); if (!m) throw new Error(`${id}: source "${x}"`); return { text: m[1], url: m[2] }; }) });
    else if (l === ':::svg') blocks.push({ type: 'svg', text: until(':::').join('\n') });
    else if (/^:::(note|warn|task)$/.test(l)) blocks.push({ type: l.slice(3) as 'note', text: until(':::').join(' ') });
    else if (l.startsWith(':::quiz ')) blocks.push({ type: 'quiz', question: l.slice(8), options: until(':::').filter(Boolean).map((o) => { const m = /^- \[( |x)\] (.*?)(?: => (.*))?$/.exec(o); if (!m) throw new Error(`${id}: quiz line "${o}"`); return { right: m[1] === 'x', text: m[2], why: m[3] ?? '' }; }) });
    else if (l.startsWith(':::')) throw new Error(`${id}: unknown block ${l}`);
    else if (/^(- |\d+\. )/.test(l)) { const ordered = /^\d/.test(l), items = [l]; while (lines.length && /^(- |\d+\. )/.test(lines[0])) items.push(lines.shift()!); blocks.push({ type: 'list', ordered, items: items.map((x) => x.replace(/^(- |\d+\. )/, '')) }); }
    else if (l.startsWith('|')) { const rows = [l]; while (lines.length && lines[0].startsWith('|')) rows.push(lines.shift()!); blocks.push({ type: 'table', rows: rows.map((r) => r.slice(1, -1).split('|').map((x) => x.trim())).filter((r) => !r.every((x) => /^-+$/.test(x))) }); }
    else { const p = [l]; while (lines.length && lines[0].trim() && !/^(## |```|:::|- |\d+\. |\|)/.test(lines[0])) p.push(lines.shift()!); blocks.push({ type: 'p', text: p.join(' ') }); }
  }
  return blocks;
}
