// Worker thread: a simulated Pico with a GDB server, so the normal debugger can be used on it.
import net from 'node:net';
import { parentPort, workerData } from 'node:worker_threads';
import { GDBConnection, GDBServer } from 'rp2040js';
import { Pico } from '../shared/pico';

const { uf2, rom } = workerData as { uf2: Uint8Array; rom: Uint8Array };
const pico = new Pico(uf2, rom), chip = pico.sim.rp2040;
let bytes: number[] = [], timer: NodeJS.Timeout | undefined, last = 0, debt = 0;
pico.onSerial = (b) => { bytes.push(b); };
const flush = () => { if (bytes.length) { parentPort!.postMessage({ serial: Uint8Array.from(bytes) }); bytes = []; } };
const target = {
  rp2040: chip,
  get executing() { return !!timer; },
  execute() {
    if (timer) return;
    pico.halted = false; last = performance.now(); debt = 0;
    timer = setInterval(() => {
      const now = performance.now(), before = pico.ms;
      debt = Math.min(debt + now - last, 100); last = now;
      pico.run(debt, { budget: 14 });
      debt -= pico.ms - before; flush();
    }, 16);
  },
  stop() { pico.halted = true; clearInterval(timer); timer = undefined; flush(); },
};
const gdb = new GDBServer(target);
// The debugger stops at every break instruction; the calls that write the flash are none.
let stop = chip.onBreak; // Every debugger that connects puts its own here.
Object.defineProperty(chip, 'onBreak', { get: () => (code: number) => { if (!pico.flashCall(code)) stop(code); }, set: (f: typeof stop) => { stop = f; } });
gdb.logger = { debug() {}, info() {}, warn() {}, error() {} };
parentPort!.on('message', (m: { send: Uint8Array }) => pico.send(m.send));
const server = net.createServer((socket) => {
  socket.setNoDelay(true);
  const c = new GDBConnection(gdb, (d) => { socket.write(d); });
  socket.on('data', (d) => c.feedData(d.toString('latin1')));
  socket.on('error', () => gdb.removeConnection(c));
  socket.on('close', () => gdb.removeConnection(c));
});
server.listen(0, '127.0.0.1', () => parentPort!.postMessage({ port: (server.address() as net.AddressInfo).port }));
