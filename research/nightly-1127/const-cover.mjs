// Which data segments the sum of constant data (check 12 of `check_heap`) covers: flip the first byte of each
// segment, call check_heap, restore. Usage: node research/nightly-1127/const-cover.mjs <app.wasm>
import { readFileSync } from 'node:fs';
import { makeRunner } from '../../bench/core.js';
const bytes = readFileSync(process.argv[2]);
let p = 8;
const b = bytes;
const leb = () => { let r = 0, s = 0, x; do { x = b[p++]; r |= (x & 0x7f) << s; s += 7; } while (x & 0x80); return r >>> 0; };
const segs = [];
while (p < b.length) {
  const id = b[p++]; const size = leb(); const end = p + size;
  if (id === 11) { const n = leb(); for (let i = 0; i < n; i++) { const fl = leb(); let off = 0; if (fl === 0) { p++; off = leb(); p++; } const len = leb(); segs.push([off, len]); p += len; } }
  p = end;
}
const r = makeRunner(new WebAssembly.Module(bytes), async () => 'x', { heapCheckEvery: 0, heapCheckWhenIdle: false });
await r.run('0 1 0').catch(() => {});
const x = r.x;
const u8 = () => new Uint8Array(x.memory.buffer);
console.log('check_heap at start', x.check_heap());
let line = [];
segs.forEach(([off, len], i) => {
  const m = u8(); const old = m[off]; m[off] = old ^ 0x01;
  const c = x.check_heap(); m[off] = old;
  line.push(`${i}@${off}+${len}:${c === 12 ? 'C' : c === 0 ? '-' : c}`);
});
console.log(line.join(' '));
