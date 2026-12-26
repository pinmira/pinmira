// Many tools write their progress to the error stream. Only lines that report a fault are shown as one.
const FAULT = /\b(error|fatal|failed|failure|unable|cannot|can't|could not|couldn't|denied|invalid|undefined reference|not in sync|not responding|no such file|mismatch|timed? ?out|exception|traceback|abort(ed)?)\b/i, FINE = /\b(no|0) (error|failure)s?\b/i;
export const isFault = (line: string) => FAULT.test(line) && !FINE.test(line);
/** Cuts a piece of output into parts of one kind each. */
export function parts(text: string, error: boolean): { text: string; error: boolean }[] {
  if (!error) return [{ text, error }];
  const out: { text: string; error: boolean }[] = [];
  for (const line of text.match(/[^\n]*\n|[^\n]+$/g) ?? []) { const bad = isFault(line), last = out.at(-1); if (last?.error === bad) last.text += line; else out.push({ text: line, error: bad }); }
  return out;
}
