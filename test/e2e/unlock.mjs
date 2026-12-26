// The finished program ignores debugging switches, so tests cannot drive it. This makes a copy of the
// program folder and opens that one lock in the copy. Usage: node unlock.mjs <app folder> <copy>
import { flipFuses, FuseV1Options, FuseVersion, getCurrentFuseWire } from '@electron/fuses';
import fs from 'node:fs';
import path from 'node:path';
const [from, to] = process.argv.slice(2).map((x) => path.resolve(x)), exe = (d) => path.join(d, 'Pinmira.exe');
const wire = await getCurrentFuseWire(exe(from)), on = (o) => wire[o] === 49; // 49 is the character "1".
const state = { runAsNode: on(FuseV1Options.RunAsNode), nodeOptions: on(FuseV1Options.EnableNodeOptionsEnvironmentVariable), inspect: on(FuseV1Options.EnableNodeCliInspectArguments), archiveCheck: on(FuseV1Options.EnableEmbeddedAsarIntegrityValidation), onlyArchive: on(FuseV1Options.OnlyLoadAppFromAsar) };
const ok = !state.runAsNode && !state.nodeOptions && !state.inspect && state.archiveCheck && state.onlyArchive;
console.log(ok ? 'OK   locks' : 'FAIL locks', JSON.stringify(state));
fs.cpSync(from, to, { recursive: true });
await flipFuses(exe(to), { version: FuseVersion.V1, [FuseV1Options.EnableNodeCliInspectArguments]: true });
process.exit(ok ? 0 : 1);
