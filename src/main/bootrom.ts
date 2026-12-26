// The start-up code inside the RP2040. Parts of it may only be shared under GPLv2, so it is not
// part of this app: it is downloaded from its publisher the first time a Pico is simulated.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';

const SOURCE = 'https://github.com/raspberrypi/pico-bootrom-rp2040/releases/download/b1/b1.elf';
const SIZE = 0x4000, SUM = '8e933262ab2faa7b332f7cc5f9feaf50a8c36092977f95f9871344f6366c2a76';
const sum = (d: Uint8Array) => crypto.createHash('sha256').update(d).digest('hex');

/** The 16 KB at address 0 of the ELF file. */
export function romImage(elf: Buffer): Buffer {
  const rom = Buffer.alloc(SIZE), table = elf.readUInt32LE(28), size = elf.readUInt16LE(42), count = elf.readUInt16LE(44);
  for (let i = 0; i < count; i++) {
    const h = table + i * size, offset = elf.readUInt32LE(h + 4), address = elf.readUInt32LE(h + 12), length = elf.readUInt32LE(h + 16);
    if (elf.readUInt32LE(h) === 1 && address + length <= SIZE) elf.copy(rom, address, offset, offset + length);
  }
  return rom;
}
export async function bootrom(dir: string, get: (url: string, init: { signal: AbortSignal }) => Promise<Response>): Promise<Uint8Array> {
  const file = path.join(dir, 'rp2040-bootrom-b1.bin');
  try { const have = fs.readFileSync(file); if (sum(have) === SUM) return new Uint8Array(have); } catch { /* Not downloaded yet. */ }
  let rom: Buffer;
  try {
    const r = await get(SOURCE, { signal: AbortSignal.timeout(30000) });
    if (!r.ok) throw new Error('HTTP ' + r.status);
    rom = romImage(Buffer.from(await r.arrayBuffer()));
  } catch (e) { throw new Error(`BOOTROM_DOWNLOAD ${e instanceof Error ? e.message : e}`); }
  if (sum(rom) !== SUM) throw new Error('BOOTROM_DOWNLOAD checksum');
  fs.mkdirSync(dir, { recursive: true }); fs.writeFileSync(file, rom);
  return new Uint8Array(rom);
}
