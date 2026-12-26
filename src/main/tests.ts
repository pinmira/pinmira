// Unit tests live in <project>/tests/<name>/<name>.ino. A test is built together with the
// project's own .h/.cpp files (not its .ino files, which hold setup and loop).
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { say } from '../shared/lang';
import { asciiWorkRoot, resource } from './engine';

export function listTests(sketch: string): string[] {
  const dir = path.join(sketch, 'tests');
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { withFileTypes: true }).filter((e) => e.isDirectory() && fs.existsSync(path.join(dir, e.name, e.name + '.ino'))).map((e) => e.name);
}

export function createTest(sketch: string, name: string): string {
  if (!/^[A-Za-z0-9_][A-Za-z0-9_-]{0,40}$/.test(name)) throw new Error('INVALID_SKETCH_NAME');
  const file = path.join(sketch, 'tests', name, name + '.ino');
  if (fs.existsSync(file)) throw new Error('EXISTS');
  const headers = fs.readdirSync(sketch).filter((f) => /\.(h|hpp)$/i.test(f));
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, `#include "pinmira_test.h"\n${headers.map((h) => `#include "${h}"\n`).join('')}
TEST(${say('toplama', 'addition')}) {
  CHECK_EQ(2 + 2, 4);
}

TEST(${say('ondalik', 'decimal')}) {
  CHECK_NEAR(10.0 / 3.0, 3.333, 0.001);
}

void setup() {
  Serial.begin(115200);
  pinmira::run();
}

void loop() {}
`);
  return file;
}

/** Copies the test and the project sources to a plain work folder and returns that folder. */
export function prepareTest(sketch: string, name: string): string {
  if (!listTests(sketch).includes(name)) throw new Error('Test not found');
  const id = crypto.createHash('sha1').update(sketch.toLowerCase()).digest('hex').slice(0, 10);
  const out = path.join(asciiWorkRoot(), 'tests', id, name);
  fs.rmSync(out, { recursive: true, force: true });
  fs.mkdirSync(out, { recursive: true });
  const copy = (from: string, to: string, deep: boolean) => {
    for (const e of fs.readdirSync(from, { withFileTypes: true })) {
      const a = path.join(from, e.name), b = path.join(to, e.name);
      if (e.isDirectory()) { if (deep) { fs.mkdirSync(b, { recursive: true }); copy(a, b, true); } } else if (/\.(h|hpp|c|cpp|cc|S|ino)$/i.test(e.name) && !(from === sketch && /\.ino$/i.test(e.name))) fs.copyFileSync(a, b);
    }
  };
  copy(sketch, out, false);
  if (fs.existsSync(path.join(sketch, 'src'))) { fs.mkdirSync(path.join(out, 'src')); copy(path.join(sketch, 'src'), path.join(out, 'src'), true); }
  copy(path.join(sketch, 'tests', name), out, true);
  if (!fs.existsSync(path.join(out, 'pinmira_test.h'))) fs.copyFileSync(resource('test', 'pinmira_test.h'), path.join(out, 'pinmira_test.h'));
  return out;
}

/** Maps a file of the work folder back to the user's file, so errors open the right place. */
export function originalFile(sketch: string, name: string, work: string, file: string): string {
  const rel = path.relative(work, file);
  if (rel.startsWith('..')) return file;
  return [path.join(sketch, 'tests', name, rel), path.join(sketch, rel)].find((f) => fs.existsSync(f)) ?? file;
}
