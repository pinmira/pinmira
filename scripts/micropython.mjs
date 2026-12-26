// Writes resources/micropython/boards.json: for which boards micropython.org publishes MicroPython, and the file of the newest release.
// Usage: node scripts/micropython.mjs   (reads about 200 pages, one after the other)
import fs from 'node:fs';
import path from 'node:path';
const site = 'https://micropython.org', out = path.resolve(import.meta.dirname, '../resources/micropython/boards.json');
const get = async (u) => { for (let i = 0; ; i++) try { const r = await fetch(u, { signal: AbortSignal.timeout(30000) }); if (!r.ok) throw new Error('HTTP ' + r.status); return await r.text(); } catch (e) { if (i > 2) throw e; await new Promise((ok) => setTimeout(ok, 2000)); } };
const clean = (s) => s.replace(/<[^>]+>/g, '').replace(/&amp;/g, '&').replace(/&#39;|&#x27;/g, "'").replace(/\s+/g, ' ').trim();
const cards = (html) => [...html.matchAll(/class="board-card" href="([A-Za-z0-9_-]+)"[^]*?board-product">([^<]*)<[^]*?board-vendor">([^<]*)</g)].map((m) => ({ id: m[1], name: clean(m[2]), vendor: clean(m[3]) }));
const first = await get(site + '/download/'), mcus = [...new Set([...first.matchAll(/\?mcu=([A-Za-z0-9]+)/g)].map((m) => m[1]))], chip = {};
for (const m of mcus) for (const c of cards(await get(`${site}/download/?mcu=${m}`))) chip[c.id] = m;
// How the file gets onto the board: a UF2 drive, the loader of Espressif (at this address), or a tool of the maker (page only).
const START = { esp32: 0x1000, esp32s2: 0x1000, esp32c5: 0x2000, esp32p4: 0x2000 };
const list = [];
for (const c of cards(first)) {
  const html = await get(`${site}/download/${c.id}/`), mcu = chip[c.id] ?? '', files = [...html.matchAll(/href="(\/resources\/firmware\/([A-Za-z0-9_.-]+?)-(\d{8})-v([\d.]+)\.(uf2|bin|hex|dfu))"/g)].filter((m) => m[2] === c.id).map((m) => ({ url: m[1], version: m[4], ext: m[5] }));
  if (!files.length) continue;
  const version = files[0].version, of = (e) => files.find((f) => f.version === version && f.ext === e)?.url, esp = /^esp/.test(mcu);
  const file = esp ? of('bin') : of('uf2'); if (!file && esp) continue;
  list.push({ ...c, mcu, version, how: esp ? 'esp' : file ? 'uf2' : 'page', ...(file ? { file } : {}), ...(esp ? { at: START[mcu] ?? 0 } : {}) });
  process.stdout.write('.');
}
fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, '[\n' + list.sort((a, b) => a.vendor.localeCompare(b.vendor) || a.name.localeCompare(b.name)).map((x) => ' ' + JSON.stringify(x)).join(',\n') + '\n]\n');
console.log(`\n${list.length} boards:`, Object.entries(Object.groupBy(list, (x) => x.how)).map(([k, v]) => `${k} ${v.length}`).join(', '));
