// Types shared by the main process, the preload bridge and the UI.
import type { LanguageItem, Texts } from './lang';
import type { Entry } from './reference';
import type { Example } from './examples';
import type { Lesson } from './lessons';
import type { Pin, PinUse } from './pins';
import type { BoardFile, PyProblem } from './python';

export interface FileNode { name: string; path: string; dir: boolean; children?: FileNode[] }

export interface PortInfo {
  address: string; label: string; protocol: string; protocolLabel: string; hardwareId: string;
  properties: Record<string, string>;
  boards: { name: string; fqbn: string }[];
}
export interface BoardItem { name: string; fqbn: string; platform: string }
export interface BoardOption { option: string; label: string; values: { value: string; label: string; selected: boolean }[] }
export interface BoardDetails {
  name: string; fqbn: string; version: string; options: BoardOption[];
  programmers: { id: string; name: string }[]; properties: Record<string, string>;
}
export interface PlatformItem {
  id: string; name: string; maintainer: string; installed: string; latest: string;
  versions: string[]; boards: string[]; deprecated: boolean;
}
export interface CommunityPack { url: string; id: string; name: string; by: string; boards: string[]; /** Lists of others this package takes its tools from. */ lists?: string[]; /** It compiles C, not C++. */ c?: boolean; /** Its programs are written with commands of its own. */ own?: boolean }
export interface LibraryItem {
  name: string; author: string; sentence: string; website: string; category: string; license: string;
  installed: string; latest: string; versions: string[]; architectures: string[]; /** Header files of the library. */ includes: string[]; examples: string[];
}
export interface Diagnostic { severity: string; message: string; file: string; line: number; column: number }
export interface Section { name: string; size: number; max: number }
export interface UsedPlatform { id: string; version: string; url: string }
export interface UsedLibrary { name: string; version: string; location: string; dir: string }
export interface CompileResult { /** Built with the pinned versions of this profile. */ profile?: string;
  ok: boolean; error?: string; ms: number; buildPath: string; fqbn: string;
  sections: Section[]; diagnostics: Diagnostic[]; libraries: UsedLibrary[]; platforms: UsedPlatform[]; properties: Record<string, string>;
}
export interface UploadResult { ok: boolean; error?: string; port?: string; missingTool?: string }
export interface SymbolItem { name: string; size: number; kind: 'flash' | 'ram' | 'both'; owner: string }
export interface SketchInfo {
  /** Settings of the project that need the user's agreement. */ risks: string[]; mainFile: string; defaultFqbn: string; defaultPort: string;
  profiles: { name: string; fqbn: string; platforms: string[]; libraries: string[] }[]; defaultProfile: string;
  /** Extra compiler flags of this project, kept in sketch.yaml. */
  flags: string;
}
export interface SerialOptions {
  path: string; baudRate: number; dataBits: 5 | 6 | 7 | 8; parity: 'none' | 'even' | 'odd'; stopBits: 1 | 1.5 | 2;
  dtr: boolean; rts: boolean;
}
export type SerialState = { open: boolean; path: string; reason?: string; logging?: string; /** Local TCP port other programs can use. */ shared?: number; dropped: number; total: number };
/** A board MicroPython is published for. `how`: by its UF2 drive, by the loader of Espressif, or only described on the page. */
export interface Firmware { id: string; name: string; vendor: string; mcu: string; version: string; how: 'uf2' | 'esp' | 'page'; file?: string; at?: number }
export interface SerialChunk { time: number; data: Uint8Array }
export interface EngineState { status: 'starting' | 'ready' | 'stopped' | 'failed'; version?: string; message?: string }
export interface Progress { task: string; text: string; percent: number; done: boolean; failed?: boolean }
export interface Settings {
  /** 'tr', 'en' or the name of a language file. */ language: string; theme: 'dark' | 'light' | 'contrast' | 'contrast-light' | 'system'; /** Suggestions while typing. */ suggest: boolean; /** File a new project starts with; empty for our own. */ template: string; /** Look for a new version once a day. */ tellUpdate: boolean; /** Version the user does not want to hear about. */ skipVersion: string; lastLook: number; simpleMode: boolean; warnings: 'none' | 'default' | 'more' | 'all';
  /** Folder that projects are synchronised with; empty is off. */ syncDir: string; /** Own shortcuts: command -> keys, only those that differ. */ keys: Record<string, string>;
  /** Finished lessons. */ learned: string[]; /** Open the detailed parts of lessons from the start. */ lessonDeep: boolean; /** Put the source into the free flash when uploading. */ attachSource: boolean;
  verbose: boolean; verifyUpload: boolean; dataDir: string; userDir: string; urls: string[];
  recent: string[]; fontSize: number; /** Save files a moment after the last key. */ autoSave: boolean; /** Interface size in percent; 0 follows the window size. */ uiScale: number; window?: { x: number; y: number; width: number; height: number; maximized: boolean }; /** Projects whose own compiler settings the user agreed to. */ trusted?: Record<string, string>; codeCheck: boolean; /** Start a new log file after this many MB; 0 is off. */ logSplit: number; boards: Record<string, { fqbn: string; port: string; programmer: string }>;
}
/** Unsaved text, with the text the file had when it was typed. */
export interface Draft { text: string; base: string }
/** What was read out of a board. */
export interface BoardReading { dir: string; file: string; /** Bytes of the program and of the whole flash. */ size: number; total: number; hash: string; texts: string[]; listing?: string; source?: { name: string; time: number; files: number }; /** The source was on the board itself, or kept by this app at the upload. */ kind?: 'attached' | 'remembered'; /** Files of a Python program, copied from the board. */ python?: { dir: string; files: number } }
export interface GitFile { path: string; state: 'new' | 'changed' | 'deleted' | 'renamed' | 'conflict'; from?: string }
/** `root` is empty when the project is not in a repository. */
export interface GitState { root: string; branch: string; ahead: number; behind: number; remote: boolean; files: GitFile[]; log: { hash: string; text: string; author: string; time: number }[] }
export interface SearchHit { file: string; line: number; text: string }
export interface CompileArgs { sketch: string; fqbn: string; profile?: string; debug?: boolean; clean?: boolean; flags?: string; /** Nothing in the output panel. */ quiet?: boolean; /** Other than in the settings. */ warnings?: 'all' }
export interface UploadArgs { sketch: string; fqbn: string; port?: string; programmer?: string; profile?: string; fields?: Record<string, string> }

export interface CodeNote extends Diagnostic { endLine: number; endColumn: number; source: string; code: string; raw: string }

export interface CrashFrame { address: string; name: string; file: string; line: number }
export interface DebugVar { name: string; value: string }
export interface DebugFrame { level: number; name: string; file: string; line: number; address: string }
export interface BreakPoint { file: string; line: number; /** Stops only when this is true, such as counter > 100. */ condition?: string }
export interface ChipRegister { name: string; address: number; bits: number; description: string; value?: number; skip?: 'read' | 'write'; failed?: boolean; fields: { name: string; low: number; width: number; description: string; value?: number; meaning?: string }[] }
export interface DebugState { /** What a watched variable was before and is now. */ change?: { name: string; before: string; now: string }; status: 'off' | 'starting' | 'running' | 'paused'; reason?: string; signal?: string; frames?: DebugFrame[]; frame?: number; variables?: DebugVar[]; registers?: DebugVar[] }
export interface LineEntry { file: string; line: number; address: number }
/** Debug information for the AVR simulator. Addresses are byte addresses. */
export interface SimType { /** Width and first bit of a bit field. */ bits?: number; shift?: number; type: 'int' | 'uint' | 'float' | 'bool' | 'pointer' | 'struct'; size: number; count: number; fields?: (SimType & { name: string; offset: number })[] }
export interface SimVar extends SimType { name: string; address: number; own?: boolean }
/** Where a value is while the program counter is between low and high, as a DWARF expression. */
export interface SimPlace { low: number; high: number; text: string }
export interface SimLocal extends SimType { name: string; scope: SimPlace[]; places: SimPlace[] }
export interface SimFunction { name: string; low: number; high: number; frame: SimPlace[]; locals: SimLocal[] }
export interface SimInfo { lines: LineEntry[]; globals: SimVar[]; functions: SimFunction[] }

/** Request/response calls: channel name -> function signature. */
export interface Calls {
  'app.info': () => { /** Where new versions can be looked up. */ repository?: string; version: string; platform: string; electron: string; portable: boolean };
  'settings.get': () => Settings;
  /** Puts a text on the clipboard, also when another window is in front. */
  'app.copy': (text: string) => void;
  'lang.list': () => LanguageItem[];
  'lang.texts': (id: string) => Texts;
  /** Shows the folder for own language files. */
  'lang.folder': () => void;
  /** Makes the interface one step bigger or smaller; 0 follows the window size again. */
  'settings.zoom': (way: 1 | -1 | 0) => Settings;
  'settings.set': (patch: Partial<Settings>) => Settings;
  'engine.state': () => EngineState;
  'engine.restart': () => void;
  'fs.openDialog': () => string | null;
  'fs.newSketch': () => string | null;
  'fs.tree': (dir: string) => FileNode[];
  'fs.read': (path: string) => string;
  /** With `expected`, fails with CHANGED_ON_DISK when the file no longer holds that text. */
  'fs.write': (path: string, text: string, expected?: string) => void;
  'fs.create': (path: string, dir: boolean) => void;
  'fs.rename': (from: string, to: string) => void;
  /** Copies an example to the user's own projects and returns the new folder. */
  'fs.examples': () => Example[];
  /** Examples that come with the selected board and the installed libraries. */
  'libs.examples': (fqbn: string) => { name: string; board: boolean; examples: string[] }[];
  /** Projects in the user's own folder. */
  'fs.sketchbook': () => { name: string; path: string; changed: number }[];
  'fs.reveal': (path: string) => void;
  'sketch.saveAs': (dir: string) => string | null;
  'sketch.archive': (dir: string) => string | null;
  'fs.example': (from: string, fqbn?: string) => string;
  'fs.trash': (path: string) => void;
  /** Unsaved text per project, kept across restarts and crashes. */
  'drafts.get': (sketch: string) => Record<string, Draft>;
  'drafts.set': (sketch: string, texts: Record<string, Draft>) => void;
  /** Opens a folder or .ino file that was dropped on the window; null when it is no project. */
  'fs.drop': (path: string) => string | null;
  /** Replaces in saved files and returns how much was changed. */
  'fs.replace': (dir: string, query: string, opts: { regex: boolean; matchCase: boolean }, text: string, file?: string) => { files: number; places: number };
  'fs.search': (dir: string, query: string, opts: { regex: boolean; matchCase: boolean }) => SearchHit[];
  'sketch.load': (dir: string) => SketchInfo;
  'sketch.pin': (args: { sketch: string; fqbn: string; name: string; libraries: UsedLibrary[]; platforms: UsedPlatform[] }) => { added: string[]; skipped: string[] };
  /** Asks the user about risky settings of the project; true when it may be used. */
  'sketch.trust': (dir: string) => boolean;
  'sketch.flags': (sketch: string, flags: string) => void;
  'tests.list': (sketch: string) => string[];
  'tests.create': (sketch: string, name: string) => string;
  /** Builds one test for the simulated Uno. */
  'tests.build': (sketch: string, name: string) => { ok: boolean; error?: string; hex?: string; file: string; diagnostics: Diagnostic[] };
  'pins.get': (fqbn: string, sketch?: string) => { pins: Pin[]; uses: PinUse[] };
  'boards.ports': () => PortInfo[];
  'boards.all': () => BoardItem[];
  'boards.details': (fqbn: string) => BoardDetails;
  'platforms.list': () => PlatformItem[];
  /** Packages of the community list whose address is not in the settings. */
  'platforms.community': () => CommunityPack[];
  'platforms.install': (id: string, version: string) => void;
  'platforms.remove': (id: string) => void;
  'index.update': () => string[];
  'libs.search': (query: string) => LibraryItem[];
  'libs.installed': () => LibraryItem[];
  /** Installed libraries with a newer version. */
  'libs.updates': () => { name: string; installed: string; latest: string }[];
  'libs.install': (name: string, version: string, alone?: boolean) => void;
  'libs.remove': (name: string) => void;
  'libs.installZip': () => string | null;
  'build.compile': (args: CompileArgs) => CompileResult;
  'build.cancel': () => void;
  'upload.fields': (fqbn: string, port: string) => { name: string; label: string; secret: boolean }[];
  'build.bootloader': (args: { fqbn: string; port: string; programmer: string }) => void;
  /** Copies the finished program into the project folder. */
  'build.export': (args: { sketch: string; fqbn: string; buildPath: string }) => { dir: string; files: string[] };
  'build.upload': (args: UploadArgs) => UploadResult;
  /** Packs the data folder and writes it to the board; without a port only the image is made. */
  'build.data': (args: { sketch: string; port: string; buildPath: string; properties: Record<string, string>; imageOnly?: boolean }) => { image: string; size: number };
  'build.symbols': (result: { buildPath: string; properties: Record<string, string> }) => SymbolItem[];
  /** The built program for the simulator: Intel HEX text, or UF2 bytes for the Pico. */
  'build.program': (buildPath: string, kind: 'hex' | 'uf2') => string | Uint8Array | null;
  /** Start-up code of the simulated Pico; downloaded once. */
  'sim.rom': () => Uint8Array;
  /** Prepares completion and checks for a project; fails with NO_CLANGD when clangd is missing. */
  'code.prepare': (args: { sketch: string; fqbn: string; profile?: string }) => void;
  'code.sync': (path: string, text: string) => void;
  'code.query': (method: string, path: string, params: Record<string, unknown>) => unknown;
  'debug.simInfo': (result: { buildPath: string; properties: Record<string, string> }) => SimInfo;
  'debug.start': (args: { sketch: string; fqbn: string; profile?: string; port: string; programmer: string; points: BreakPoint[]; /** The program also stops when one of these variables changes. */ changes?: string[]; external?: string; simulate?: boolean }) => void;
  'debug.command': (c: 'continue' | 'pause' | 'next' | 'step' | 'finish') => void;
  'debug.breakpoints': (points: BreakPoint[], changes?: string[]) => void;
  /** Gives a variable a new value while the program is paused; returns the variables of the frame. */
  'debug.assign': (name: string, value: string, frame: number) => DebugVar[];
  'debug.memory': (where: string, count: number) => { address: number; bytes: Uint8Array };
  'debug.peripherals': () => { name: string; group: string; description: string }[];
  /** Registers whose reading changes something in the chip are read only when they are named in `force`. */
  'debug.peripheral': (name: string, force?: string) => ChipRegister[];
  'debug.frame': (level: number) => DebugVar[];
  'debug.evaluate': (expression: string) => string;
  'debug.stop': () => void;
  /** Serial input for a chip that is simulated on this side. */
  'debug.send': (data: Uint8Array) => void;
  /** Source lines for a crash report found in monitor text. */
  'crash.decode': (text: string, build: { buildPath: string; properties: Record<string, string> }) => CrashFrame[];
  'window.detach': (view: 'monitor' | 'plotter') => void;
  'serial.now': () => { state: SerialState; recent: SerialChunk[] };
  'serial.open': (options: SerialOptions) => void;
  'serial.close': () => void;
  'serial.write': (data: Uint8Array) => void;
  'serial.signals': (s: { dtr?: boolean; rts?: boolean }) => void;
  'serial.log': (on: boolean) => string | null;
  /** Opens or closes a TCP port on this computer that carries the serial data both ways. */
  'serial.share': (on: boolean) => void;
  'serial.saveText': (name: string, text: string) => string | null;
  'shell.open': (url: string) => void;
  /** `ask`: put the question about a repository again that was answered with no. */
  /** Another window with its own project, port and engine. */
  'window.new': (dir?: string) => void;
  /** Reads the program of the connected board into a folder. */
  'learn.list': () => Lesson[];
  /** What every command does. */
  'learn.reference': () => Entry[];
  /** Builds the code of a lesson for the simulated Uno. */
  'learn.build': (code: string) => { hex?: string; error?: string; errors: { line: number; column: number; message: string }[]; /** Not wrong, but probably not meant. */ warnings: { line: number; column: number; message: string }[] };
  /** Saves the code of a lesson as a project of its own. */
  'learn.project': (id: string, code: string, python?: boolean) => string;
  /** Makes a folder with a main.py. */
  'fs.newPython': () => string | null;
  /** The compiler of MicroPython looks for mistakes; nothing is run. */
  'py.check': (name: string, text: string) => PyProblem | null;
  /** Runs a program on the board without storing it. */
  /** `keep`: the variables of the last run stay, for running a few lines after it. */
  'py.run': (port: string, name: string, code: string, keep?: boolean) => void;
  /** Sets the clock of the board; returns what it shows afterwards. */
  'py.clock': (port: string) => string;
  'py.packages': () => { name: string; version: string; description: string }[];
  'py.addPackage': (dir: string, name: string) => { version: string; files: string[] };
  'py.stop': () => void;
  'py.restart': (port: string) => void;
  /** Writes the changed files of a project to the board and starts it. */
  'py.upload': (port: string, dir: string) => { sent: string[]; same: number };
  'py.files': (port: string) => { files: BoardFile[]; free: number; space: number; machine: string; release: string };
  /** Copies a file of the board into the project; `into` empty: only its text is wanted. */
  'py.get': (port: string, file: string, dir: string) => string;
  'py.remove': (port: string, file: string) => void;
  'py.boards': () => Firmware[];
  /** Puts MicroPython on a board. Everything on it is erased. */
  'py.install': (id: string, port: string) => void;
  /** MicroPython for the simulated Pico. */
  'py.program': () => Uint8Array;
  /** Files of a project for the simulated board. */
  'py.project': (dir: string) => { path: string; data: Uint8Array }[];
  'chip.read': (args: { fqbn: string; port: string; sketch: string; programmer?: string }) => BoardReading;
  /** Opens the source found in a reading as a new project. */
  'chip.source': (file: string) => string;
  /** Writes a program that was read earlier back to a board. */
  'chip.write': (args: { fqbn: string; port: string; sketch: string; programmer?: string }) => string | null;
  'wifi.versions': (fqbn: string) => { module: string; version: string; latest: boolean }[];
  'wifi.write': (args: { fqbn: string; port: string; firmware?: string; hosts?: string[] }) => void;
  /** Chooses the folder projects are synchronised with. */
  'sync.choose': () => string | null;
  'sync.preview': (dir: string) => { path: string; change: 'send' | 'receive' | 'removeThere' | 'removeHere' | 'conflict' }[];
  'sync.run': (dir: string, choose: Record<string, 'mine' | 'theirs'>) => { done: number; left: string[] };
  'git.state': (dir: string, ask?: boolean) => GitState;
  'git.old': (dir: string, file: string) => string;
  'git.init': (dir: string) => void;
  'git.commit': (dir: string, files: string[], text: string) => void;
  'git.identity': (dir: string, name: string, email: string) => void;
  /** Puts a file back to the last commit; a new file goes to the recycle bin. */
  'git.discard': (dir: string, file: GitFile) => void;
  'git.sync': (dir: string, way: 'push' | 'pull') => string;
  /** Downloads the new version, checks it and starts its installer. */
  'app.install': () => void;
  'app.guide': () => void;
  'app.licences': () => void;
  /** The newest published version, when it is newer than this one. */
  'app.update': () => { version: string; url: string; canInstall: boolean } | null;
  /** The project the program was started with, once. */
  'app.startWith': () => string | null;
}
/** Events pushed from the main process. */
export interface Events {
  'engine.state': EngineState;
  'ports': PortInfo[];
  'output': { text: string; error: boolean };
  'progress': Progress;
  'serial.data': SerialChunk[];
  'serial.state': SerialState;
  /** Another start of the program was asked to open this project. */
  'open.project': string;
  'py.running': boolean;
  /** A program ended; with what error, if any. */
  'py.done': PyProblem | undefined;
  /** For the window of the monitor: what it should show now. */
  'window.view': 'monitor' | 'plotter';
  'files.changed': { dir: string };
  'code.notes': { file: string; list: CodeNote[] };
  'code.state': 'ready' | 'failed';
  'debug.state': DebugState;
  'debug.log': string;
  'debug.serial': Uint8Array;
}
export interface Bridge {
  call<K extends keyof Calls>(name: K, ...args: Parameters<Calls[K]>): Promise<ReturnType<Calls[K]>>;
  on<K extends keyof Events>(name: K, cb: (payload: Events[K]) => void): () => void;
}
