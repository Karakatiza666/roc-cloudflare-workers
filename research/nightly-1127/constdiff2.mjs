// The rounds of bench/stack-test.mjs (64 tasks at random depths, 3 waits each) with no heap check in the runner,
// then check_heap and the changed bytes of the data segment. Usage: node research/nightly-1127/constdiff2.mjs <app_stack.wasm> <max>
import { readFileSync } from 'node:fs';
import { makeRunner } from '../../bench/core.js';
const module = new WebAssembly.Module(readFileSync(process.argv[2]));
const max = Number(process.argv[3] ?? 2000);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const io = async () => { await sleep(Math.random() * 10); return 'x'; };
const r = makeRunner(module, io, { heapCheckEvery: 0 });
await r.run('0 1 0');
const x = r.x;
const lo = 1048576, hi = lo + 40000;
const before = new Uint8Array(x.memory.buffer).slice(lo, hi);
for (const n of [1, 2, 4, 8, 16, 32, 64]) {
  const depths = Array.from({ length: n }, () => 10 + Math.floor(Math.random() * (max - 9)));
  const res = await Promise.all(depths.map((d, i) => r.run(`${i + 1} ${d} 3`)));
  const bad = res.filter((v) => v.body !== 'bad=0').length;
  const after = new Uint8Array(x.memory.buffer).slice(lo, hi);
  const runs = [];
  let start = -1;
  for (let i = 0; i <= before.length; i++) {
    const d = i < before.length && before[i] !== after[i];
    if (d && start < 0) start = i;
    if (!d && start >= 0) { runs.push(`${lo + start}+${i - start}`); start = -1; }
  }
  console.log(`tasks ${n}: bad ${bad}, check_heap ${x.check_heap()}, changed: ${runs.slice(0, 30).join(' ')}`);
}
