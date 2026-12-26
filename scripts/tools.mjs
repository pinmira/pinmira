// Versions and checksums as published on the release pages of both projects.
import fs from 'node:fs';
import path from 'node:path';

const cli = (name, sha256) => ({ url: `https://github.com/arduino/arduino-cli/releases/download/v1.6.1/arduino-cli_1.6.1_${name}`, sha256 });
const clangd = (name, sha256) => ({ url: `https://github.com/clangd/clangd/releases/download/23.1.0/clangd-${name}-23.1.0.zip`, sha256 });
const mac = clangd('mac', '1082e6638223b785ca2daf0939f13afcd0bb95c84ee9a4bbaff4745365159253');
const exe = (n, target) => (target.startsWith('win32') ? n + '.exe' : n);
/** Not every way of unpacking and copying keeps the right to run a program. */
const runs = (file, target) => { if (!target.startsWith('win32')) fs.chmodSync(file, 0o755); };

export const tools = {
  'arduino-cli': {
    version: '1.6.1',
    files: {
      'win32-x64': cli('Windows_64bit.zip', 'af2575009a30a0e7963985322857c8ec2439f8ed026c06f293219ee314f99d87'),
      'linux-x64': cli('Linux_64bit.tar.gz', 'dfc19ec8da960ac5ab8b527a8964ce1ba9252b29bf025971c496efc3294f24c4'),
      'linux-arm64': cli('Linux_ARM64.tar.gz', '99d1399218d0ff6979356c922a90758829537ca69835dc0cd85244cf6bb985c6'),
      'darwin-x64': cli('macOS_64bit.tar.gz', 'b8573ef13a7bac853028d70dcb286df98ca925f5f747c03f3f3adebf012c8271'),
      'darwin-arm64': cli('macOS_ARM64.tar.gz', 'cd697d98d9ae4453e20d3858cb10526180a6cf1d56bf410894ffaee74a8e1c72'),
    },
    install(from, bin, target) {
      fs.copyFileSync(path.join(from, exe('arduino-cli', target)), path.join(bin, exe('arduino-cli', target)));
      runs(path.join(bin, exe('arduino-cli', target)), target);
      fs.copyFileSync(path.join(from, 'LICENSE.txt'), path.join(bin, 'LICENSE.arduino-cli.txt'));
    },
  },
  clangd: {
    version: '23.1.0', optional: true, // The app works without it, only code completion is off.
    files: {
      'win32-x64': clangd('windows', '23412a240756a162e7b98a282f36aa2a23a88db5ce16a0cbc4fef7253768c810'),
      'linux-x64': clangd('linux', 'e53b1a96196095faedb7642cf64964f7fb9ad4a0c1f00dd2c172a3d9dcbafdfd'),
      'darwin-x64': mac, 'darwin-arm64': mac,
    },
    install(from, bin, target) {
      const to = path.join(bin, 'clangd');
      fs.rmSync(to, { recursive: true, force: true });
      // clangd only needs the compiler's own headers; the libraries beside them are for finished programs.
      fs.cpSync(path.join(from, 'clangd_23.1.0'), to, { recursive: true, filter: (f) => !/[\\/]lib[\\/]clang[\\/][^\\/]+[\\/](lib|share)$/.test(f) });
      runs(path.join(to, 'bin', exe('clangd', target)), target);
    },
  },
};
