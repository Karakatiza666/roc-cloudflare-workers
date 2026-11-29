// One task at depth d (3 waits), then check_heap (12: constant data, which has the canary at 8 to 12 KiB).
// Usage: node research/nightly-1127/constdiff3.mjs <app_stack.wasm> <d>...
import { readFileSync } from 'node:fs';
import { makeRunner } from '../../bench/core.js';
const module = new WebAssembly.Module(readFileSync(process.argv[2]));
for (const d of process.argv.slice(3).map(Number)) {
  const r = makeRunner(module, async () => 'x', { heapCheckEvery: 0 });
  const res = await r.run(`1 ${d} 3`);
  const m = new Uint32Array(r.x.memory.buffer, 8192, 1024);
  let damaged = 0;
  for (const w of m) if (w !== 0x4a6f79c5) damaged++;
  console.log(`depth ${d}: ${res.body ?? res.trap}, check_heap ${r.x.check_heap()}, canary words damaged ${damaged}, stack_canary_ok ${r.x.stack_canary_ok?.()}`);
}
