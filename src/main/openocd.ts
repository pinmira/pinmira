// DebugOpenOCDServerConfiguration arrives packed inside a protobuf Any. It has three string
// fields (1 path, 2 scripts_dir, 3 repeated scripts), so a few lines are enough to read it.
export function decodeOpenOcd(b: Uint8Array): { path: string; scripts_dir: string; scripts: string[] } {
  const out = { path: '', scripts_dir: '', scripts: [] as string[] };
  let i = 0;
  const number = () => { let v = 0, shift = 0, x: number; do { x = b[i++]; v += (x & 127) * 2 ** shift; shift += 7; } while (x & 128); return v; };
  while (i < b.length) {
    const tag = number();
    if ((tag & 7) !== 2) break;
    const n = number(), s = Buffer.from(b.subarray(i, i + n)).toString('utf8');
    i += n;
    if (tag >> 3 === 1) out.path = s; else if (tag >> 3 === 2) out.scripts_dir = s; else if (tag >> 3 === 3) out.scripts.push(s);
  }
  return out;
}
