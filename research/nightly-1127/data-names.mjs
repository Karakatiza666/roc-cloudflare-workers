// The data segments of a linked wasm module: address, size and name (the `name` section, subsection 9).
// Usage: node research/nightly-1127/data-names.mjs <app.wasm> [max lines]
import { readFileSync } from 'node:fs';
const b = readFileSync(process.argv[2]);
const max = Number(process.argv[3] ?? 1000);
let p = 8;
const leb = () => { let r = 0, s = 0, x; do { x = b[p++]; r |= (x & 0x7f) << s; s += 7; } while (x & 0x80); return r >>> 0; };
const str = () => { const n = leb(); const t = b.subarray(p, p + n).toString(); p += n; return t; };
const segs = [];
const names = new Map();
while (p < b.length) {
  const id = b[p++]; const size = leb(); const end = p + size;
  if (id === 11) {
    const n = leb();
    for (let i = 0; i < n; i++) { const fl = leb(); let off = 0; if (fl === 0) { p++; off = leb(); p++; } const len = leb(); segs.push([off, len]); p += len; }
  } else if (id === 0 && str() === 'name') {
    while (p < end) {
      const sub = b[p++]; const len = leb(); const sEnd = p + len;
      if (sub === 9) { const n = leb(); for (let i = 0; i < n; i++) { const idx = leb(); names.set(idx, str()); } }
      p = sEnd;
    }
  }
  p = end;
}
segs.slice(0, max).forEach(([off, len], i) => console.log(i, off, len, names.get(i) ?? '?'));
