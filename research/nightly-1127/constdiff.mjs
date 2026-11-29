// Which bytes of the data segment change in a request of bench/out/app_stack.wasm (the "12 constant data" heap check
// of bench/stack-test.mjs with nightly 2026-11-27). Usage: node research/nightly-1127/constdiff.mjs <app.wasm> [request]
import { readFileSync } from 'node:fs';
import { makeRunner } from '../../bench/core.js';
const module = new WebAssembly.Module(readFileSync(process.argv[2]));
const req = process.argv[3] ?? '1 10 3';
const io = async () => 'x';
const r = makeRunner(module, io);
await r.run('0 1 0');
const x = r.x;
const mem = () => new Uint8Array(x.memory.buffer);
const lo = 1048576, hi = lo + 40000;
const before = mem().slice(lo, hi);
const res = await r.run(req);
console.log('request', req, '->', res.body ?? res.trap, 'check_heap', x.check_heap());
const after = mem().slice(lo, hi);
let runs = [], start = -1;
for (let i = 0; i <= before.length; i++) {
  const d = i < before.length && before[i] !== after[i];
  if (d && start < 0) start = i;
  if (!d && start >= 0) { runs.push([lo + start, i - start]); start = -1; }
}
console.log('changed ranges (addr, len):', runs.slice(0, 40).map(([a, n]) => `${a}+${n}`).join(' '), runs.length > 40 ? `... ${runs.length}` : '');
