/** Jobs given to the returned function run one after the other; one that fails does not stop the next. */
export function inTurn() {
  let last: Promise<unknown> = Promise.resolve();
  return <T>(f: () => Promise<T>): Promise<T> => { const run = last.then(f); last = run.catch(() => {}); return run; };
}
