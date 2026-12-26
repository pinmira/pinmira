// Collects the licence texts of everything that ships inside the app.
import fs from 'node:fs';
import path from 'node:path';
const root = path.resolve(import.meta.dirname, '..'), pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
// Dev dependencies that are bundled into the window code.
const start = [...Object.keys(pkg.dependencies), 'react', 'react-dom', 'zustand', 'uplot', 'monaco-editor', 'avr8js', 'rp2040js'];
const seen = new Map(), missing = [];
const find = (name, from) => { for (let d = from; ; d = path.dirname(d)) { const p = path.join(d, 'node_modules', name); if (fs.existsSync(path.join(p, 'package.json'))) return p; if (path.dirname(d) === d) return undefined; } };
const visit = (name, from) => {
  const dir = find(name, from);
  if (!dir) return;
  const p = JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8')), id = `${p.name}@${p.version}`;
  if (seen.has(id)) return;
  const f = fs.readdirSync(dir).filter((x) => /^(licen[cs]e|copying|notice|thirdpartynotices)/i.test(x) && fs.statSync(path.join(dir, x)).isFile());
  if (!f.length) missing.push(`${id} (${p.license})`);
  seen.set(id, { license: typeof p.license === 'string' ? p.license : p.license?.type ?? 'see text', url: p.repository?.url ?? p.repository ?? p.homepage ?? '', text: f.map((x) => fs.readFileSync(path.join(dir, x), 'utf8').trim()).join('\n\n') });
  for (const d of Object.keys({ ...p.dependencies, ...p.optionalDependencies })) visit(d, dir);
};
for (const n of start) visit(n, root);
let out = `THIRD-PARTY NOTICES

arduino-cli 1.6.1, GPL-3.0. Shipped unmodified as a separate program that this app starts and
talks to over gRPC. Source code: https://github.com/arduino/arduino-cli/tree/v1.6.1
The .proto files in resources/proto come from the same repository.

clangd 23.1.0, Apache-2.0 with LLVM exceptions. Shipped unmodified as a separate program in
resources/bin/clangd, with its licence in LICENSE.TXT there.
Source code: https://github.com/llvm/llvm-project/tree/llvmorg-23.1.0

MicroPython 1.29.0, MIT. The program for the Raspberry Pi Pico (RPI_PICO.uf2) and the WebAssembly build that
checks Python files are shipped unmodified in resources/micropython, with the licence and the list of the
parts inside (Pico SDK, TinyUSB, littlefs and others) in LICENSE there.
Source code: https://github.com/micropython/micropython/tree/v1.29.0
MicroPython for other boards is downloaded from https://micropython.org when the user installs it, and
esptool (GPL-2.0-or-later) from https://github.com/espressif/esptool if no ESP32 package is installed.

Electron and Chromium: see LICENSE.electron.txt and LICENSES.chromium.html next to the program.

Board packages, compilers and libraries are downloaded by the user from their publishers and
are not part of this app. The start-up code of the RP2040 is not part of this app either: it is
downloaded from https://github.com/raspberrypi/pico-bootrom-rp2040 the first time a Raspberry Pi
Pico is simulated. arduino-fwuploader (AGPL-3.0) is downloaded from
https://github.com/arduino/arduino-fwuploader the first time a WiFi module is updated.
xPack OpenOCD (GPL-2.0) is downloaded from https://github.com/xpack-dev-tools/openocd-xpack the first
time a chip is read or written through a debug probe, if no installed board package brings it.
`;
for (const [id, x] of [...seen].sort()) out += `\n${'='.repeat(78)}\n${id}\nLicence: ${x.license}\n${x.url}\n\n${x.text}\n`;
fs.writeFileSync(path.join(root, 'THIRD_PARTY_NOTICES.txt'), out);
const count = {}; for (const x of seen.values()) count[x.license] = (count[x.license] ?? 0) + 1;
console.log(seen.size, 'packages', count); if (missing.length) console.log('no licence file:', missing.join(', '));
