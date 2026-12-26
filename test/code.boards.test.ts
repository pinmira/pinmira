// Runs the real clangd on fixtures/TwoTabs for every board that has a compile database in
// PINMIRA_CODE_DB/<name>. A correct project must show no errors. Skipped when not set.
import fs from 'node:fs';
import path from 'node:path';
import { afterAll, describe, expect, it } from 'vitest';
import { CodeService } from '../src/main/lsp';
import type { Diagnostic } from '../src/shared/api';

const root = process.env.PINMIRA_CODE_DB, sketch = path.resolve(import.meta.dirname, 'fixtures/TwoTabs');
const boards = root ? fs.readdirSync(root).filter((d) => fs.existsSync(path.join(root, d, 'compile_commands.json'))) : [];
describe.skipIf(!boards.length)('code intelligence per board', () => {
  const s = new CodeService('');
  let seen = new Map<string, Diagnostic[]>();
  s.on('diagnostics', (d: { file: string; list: Diagnostic[] }) => seen.set(path.basename(d.file), d.list));
  afterAll(() => s.stop());
  const main = path.join(sketch, 'TwoTabs.ino'), text = fs.readFileSync(main, 'utf8');
  const at = (find: string, add = 0) => { const i = text.indexOf(find) + add, before = text.slice(0, i); return { line: before.split('\n').length - 1, character: i - before.lastIndexOf('\n') - 1 }; };

  it.each(boards)('%s', async (b) => {
    seen = new Map();
    s.stop();
    const t = Date.now();
    await s.load(sketch, path.join(root!, b));
    while (seen.size < 4 && Date.now() - t < 60000) await new Promise((r) => setTimeout(r, 50));
    const ms = Date.now() - t;
    const items = (await s.query('textDocument/completion', main, { position: at('motor.run', 6) })) as { items: { label: string }[] };
    const def = (await s.query('textDocument/definition', main, { position: at('scaled(4)') })) as { uri: string }[];
    const refs = (await s.query('textDocument/references', main, { position: at('report("x"'), context: { includeDeclaration: true } })) as { uri: string }[];
    console.log(`${b}: ${ms} ms, ${[...seen.values()].flat().length} notes, ${refs.length} refs`);
    const errors = [...seen].flatMap(([f, l]) => l.filter((d) => d.severity === 'ERROR').map((d) => `${f}:${d.line} ${d.message}`));
    expect(errors).toEqual([]);
    expect([...seen.keys()].sort()).toEqual(['TwoTabs.ino', 'b_report.ino', 'motor.cpp', 'motor.h']);
    expect(items.items.map((i) => i.label.trim())).toContain('run(int speed)');
    expect(def.map((d) => path.basename(d.uri))).toEqual(['b_report.ino']);
    expect(refs.length).toBeGreaterThanOrEqual(3);
  }, 90000);
});
