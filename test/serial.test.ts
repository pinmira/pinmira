// The serial service on a simulated port of the serialport project; no board needed.
import { createRequire } from 'node:module';
import { afterEach, beforeEach, expect, it, vi } from 'vitest';
import type { SerialChunk, SerialState } from '../src/shared/api';
vi.mock('serialport', async (load) => ({ ...(await load<typeof import('serialport')>()), SerialPort: (await load<typeof import('serialport')>()).SerialPortMock }));
import { SerialService } from '../src/main/serial';

// The same copy that serialport itself loads.
const { MockBinding } = createRequire(import.meta.url)('@serialport/binding-mock') as { MockBinding: { reset(): void; createPort(path: string, o: { echo: boolean; record: boolean }): void } };

const options = { path: 'COM7', baudRate: 115200, dataBits: 8 as const, parity: 'none' as const, stopBits: 1 as const, dtr: true, rts: false };
let s: SerialService, got: Buffer[], states: SerialState[];
// The port object is private on purpose; the test plays the board at the other end of the cable.
const board = () => (s as unknown as { port: { port: { emitData(d: Buffer): void; lastWrite?: Buffer; openOptions: { baudRate: number } } & { close(): Promise<void> }; emit(n: string, e?: Error): void } }).port;
const wait = async (f: () => boolean) => { for (let i = 0; i < 300 && !f(); i++) await new Promise((r) => setTimeout(r, 10)); expect(f()).toBe(true); };
beforeEach(() => { MockBinding.reset(); MockBinding.createPort('COM7', { echo: false, record: true }); s = new SerialService(); got = []; states = []; s.on('data', (l: SerialChunk[]) => l.forEach((c) => got.push(Buffer.from(c.data)))); s.on('state', (x) => states.push(x)); });
afterEach(() => s.close());

it('opens, receives, sends and closes', async () => {
  await s.open(options);
  expect(states.at(-1)).toMatchObject({ open: true, path: 'COM7' });
  board().port.emitData(Buffer.from('merhaba\n'));
  await wait(() => Buffer.concat(got).toString() === 'merhaba\n');
  await s.write(Buffer.from('led 1\n'));
  await wait(() => board().port.lastWrite?.toString() === 'led 1\n');
  await s.signals({ dtr: false }); expect(s.current).toMatchObject({ dtr: false, rts: false });
  await s.close(); expect(s.current).toBeUndefined(); expect(states.at(-1)!.open).toBe(false);
  await expect(s.write(Buffer.from('x'))).rejects.toThrow('PORT_CLOSED');
  await s.open({ ...options, baudRate: 9600 }); expect(board().port.openOptions.baudRate).toBe(9600);
});
it('reports a port that does not exist and stays usable', async () => {
  await expect(s.open({ ...options, path: 'COM99' })).rejects.toThrow(/COM99|exist/i);
  await s.open(options); expect(s.current?.path).toBe('COM7');
});
it('notices when the cable is pulled', async () => {
  await s.open(options); const p = board();
  await p.port.close(); p.emit('close', new Error('disconnected'));
  await wait(() => states.at(-1)?.open === false);
  expect(states.at(-1)!.reason).toBe('disconnected'); expect(s.current).toBeUndefined();
});
it('loses nothing at 2 Mbaud', async () => {
  await s.open({ ...options, baudRate: 2_000_000 });
  // 200 kB is one second of data at that speed.
  const sent = Buffer.from(Array.from({ length: 200_000 }, (_, i) => (i * 7 + (i >> 8)) & 255));
  for (let i = 0; i < sent.length; i += 1000) { board().port.emitData(sent.subarray(i, i + 1000)); if (i % 20000 === 0) await new Promise((r) => setTimeout(r, 5)); }
  await wait(() => got.reduce((n, b) => n + b.length, 0) >= sent.length);
  expect(Buffer.concat(got).equals(sent)).toBe(true); expect(s.now().state.dropped).toBe(0);
});
