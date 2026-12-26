import { languages } from './languages';
import { app } from 'electron';
import fs from 'node:fs';
import path from 'node:path';
import type { Draft, Settings } from '../shared/api';
import { swapIn } from './files';

export const DEFAULT_URLS = [
  'https://espressif.github.io/arduino-esp32/package_esp32_index.json',
  'https://arduino.esp8266.com/stable/package_esp8266com_index.json',
  'https://github.com/earlephilhower/arduino-pico/releases/download/global/package_rp2040_index.json',
  'https://github.com/stm32duino/BoardManagerFiles/raw/main/package_stmicroelectronics_index.json',
  'https://adafruit.github.io/arduino-board-index/package_adafruit_index.json',
  'https://raw.githubusercontent.com/sparkfun/Arduino_Boards/master/IDE_Board_Manager/package_sparkfun_index.json',
  'https://www.pjrc.com/teensy/package_teensy_index.json',
  'https://github.com/openwch/board_manager_files/raw/main/package_ch32v_index.json',
  'https://files.seeedstudio.com/arduino/package_seeeduino_boards_index.json',
  'https://sandeepmistry.github.io/arduino-nRF5/package_nRF5_boards_index.json',
  'https://siliconlabs.github.io/arduino/package_arduinosilabs_index.json',
  'https://github.com/Infineon/Assets/releases/download/current/package_infineon_index.json',
  'https://raw.githubusercontent.com/teddokano/mcx-arduino-core/main/package_nxp_mcx_index.json',
  'https://mcudude.github.io/MiniCore/package_MCUdude_MiniCore_index.json',
  'https://mcudude.github.io/MegaCore/package_MCUdude_MegaCore_index.json',
  'https://mcudude.github.io/MightyCore/package_MCUdude_MightyCore_index.json',
  'https://mcudude.github.io/MicroCore/package_MCUdude_MicroCore_index.json',
  'https://felias-fogg.github.io/ATTinyCore/package_drazzy.com_ATTinyCore_index.json',
];

/** With a "portable" folder next to the program, everything stays inside that folder. */
export const portableRoot = (): string | undefined => {
  const d = path.join(path.dirname(app.getPath('exe')), 'portable');
  return app.isPackaged && fs.existsSync(d) ? d : undefined;
};

function defaultDataDir(): string {
  if (process.platform === 'win32') return path.join(process.env.LOCALAPPDATA ?? app.getPath('appData'), 'Arduino15');
  if (process.platform === 'darwin') return path.join(app.getPath('home'), 'Library', 'Arduino15');
  return path.join(app.getPath('home'), '.arduino15');
}

/** Reads one of our own files. Only a missing file counts as empty: a file that another program holds for a moment is tried again. */
function load(f: string): Record<string, never> | undefined {
  for (let i = 0; ; i++) {
    try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch (e) {
      const code = (e as NodeJS.ErrnoException).code;
      if (code === 'ENOENT') return undefined;
      if (code && i < 40) { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 50); continue; }
      // Damaged or still locked: keep what is there under another name instead of writing over it.
      try { fs.copyFileSync(f, `${f}.${Date.now()}.bak`); } catch { /* Nothing more to save. */ }
      return undefined;
    }
  }
}
const firstLanguage = (l: string) => { const id = l.slice(0, 2).toLowerCase(); return id === 'tr' || languages().some((x) => x.id === id) ? id : 'en'; };
const file = () => path.join(app.getPath('userData'), 'settings.json');
let current: Settings | undefined;

export function getSettings(): Settings {
  if (current) return current;
  const defaults: Settings = {
    language: firstLanguage(app.getLocale()), theme: 'dark', suggest: true, template: '', tellUpdate: true, skipVersion: '', lastLook: 0, simpleMode: false, warnings: 'default',
    verbose: false, verifyUpload: true, dataDir: process.env.PINMIRA_DATA ?? defaultDataDir(),
    userDir: process.env.PINMIRA_USER ?? path.join(app.getPath('documents'), 'Arduino'),
    urls: DEFAULT_URLS, recent: [], fontSize: 14, uiScale: 0, autoSave: false, syncDir: '', attachSource: false, learned: [], lessonDeep: false, keys: {}, codeCheck: true, logSplit: 0, boards: {},
  };
  current = { ...defaults, ...load(file()) };
  // The drive letter can change between computers, so these are never taken from the file.
  const p = portableRoot();
  if (p) current = { ...current!, dataDir: path.join(p, 'boards'), userDir: path.join(p, 'projects') };
  return current!;
}

export function setSettings(patch: Partial<Settings>): Settings {
  current = { ...getSettings(), ...patch };
  fs.mkdirSync(path.dirname(file()), { recursive: true });
  swapIn(file(), JSON.stringify(current, null, 2), { tmp: file() + '.tmp', direct: true });
  return current;
}

const draftFile = () => path.join(app.getPath('userData'), 'drafts.json');
let drafts: Record<string, Record<string, Draft>> | undefined;
function allDrafts() {
  return (drafts ??= load(draftFile()) ?? {});
}
export const getDrafts = (sketch: string): Record<string, Draft> => allDrafts()[sketch] ?? {};
export function setDrafts(sketch: string, texts: Record<string, Draft>) {
  const all = allDrafts();
  if (Object.keys(texts).length) all[sketch] = texts; else if (all[sketch]) delete all[sketch]; else return;
  fs.mkdirSync(path.dirname(draftFile()), { recursive: true });
  swapIn(draftFile(), JSON.stringify(all), { tmp: draftFile() + '.tmp', direct: true });
}
