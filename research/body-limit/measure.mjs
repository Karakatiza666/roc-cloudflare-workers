// The memory cost of a body read into wasm, by body size (research/body-limit/README.md, "Measured").
// node research/body-limit/measure.mjs <app.wasm>   (app.wasm: research/body-limit/app.roc on the production platform)
// A local server gives a GitHub-like release list of about N bytes. For each size and each route (bytes, text,
// json) a new instance runs one request, and the line has the `x-roc-stats` fields `livePeak` (the peak of live
// wasm heap bytes in the request) and `mem` (the wasm memory after the request, it never gets smaller).
// Sizes are at most 32 MiB, and each request has a timeout of 60 s: no stress run.
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { makeHandler } from '../../bench/cf-node.mjs';

const module = new WebAssembly.Module(readFileSync(process.argv[2]));
const MiB = 1 << 20;

// One asset of a GitHub release (about 1.2 KB of JSON, the fields of the REST API).
const asset = (r, i) => ({
  url: `https://api.github.com/repos/roc-lang/nightlies/releases/assets/${r * 1000 + i}`,
  id: r * 1000 + i,
  node_id: 'RA_kwDOJ' + String(r * 1000 + i).padStart(12, '0'),
  name: `roc_nightly-linux_x86_64-2026-11-${String(r % 30).padStart(2, '0')}-${i}.tar.gz`,
  label: '',
  uploader: { login: 'github-actions[bot]', id: 41898282, node_id: 'MDM6Qm90NDE4OTgyODI=', avatar_url: 'https://avatars.githubusercontent.com/in/15368?v=4', gravatar_id: '', url: 'https://api.github.com/users/github-actions%5Bbot%5D', html_url: 'https://github.com/apps/github-actions', type: 'Bot', site_admin: false },
  content_type: 'application/gzip',
  state: 'uploaded',
  size: 50_000_000 + i,
  download_count: i * 7,
  created_at: '2026-11-27T09:00:00Z',
  updated_at: '2026-11-27T09:01:00Z',
  browser_download_url: `https://github.com/roc-lang/nightlies/releases/download/nightly-${r}/roc-${i}.tar.gz`,
});
const release = (r, assets) => ({
  url: `https://api.github.com/repos/roc-lang/nightlies/releases/${r}`,
  html_url: `https://github.com/roc-lang/nightlies/releases/tag/nightly-${r}`,
  id: r,
  tag_name: `nightly-2026-11-${r}`,
  target_commitish: 'main',
  name: `nightly ${r}`,
  draft: false,
  prerelease: true,
  created_at: '2026-11-27T09:00:00Z',
  published_at: '2026-11-27T09:05:00Z',
  assets: Array.from({ length: assets }, (_, i) => asset(r, i)),
  body: 'x'.repeat(400),
});
// A list of about `bytes` bytes: releases of 10 assets each.
const body = (bytes) => {
  const one = JSON.stringify(release(1, 10)).length + 1;
  const n = Math.max(1, Math.round(bytes / one));
  return Buffer.from(JSON.stringify(Array.from({ length: n }, (_, r) => release(r, 10))));
};

const bodies = new Map();
const server = createServer((req, res) => {
  const n = Number(new URL(req.url, 'http://x').searchParams.get('n'));
  if (!bodies.has(n)) bodies.set(n, body(n));
  const b = bodies.get(n);
  res.writeHead(200, { 'content-type': 'application/json', 'content-length': b.length });
  res.end(b);
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const base = `http://127.0.0.1:${server.address().port}/`;

const rows = [];
for (const size of [1, 4, 8, 16, 32].map((m) => m * MiB)) {
  for (const route of ['bytes', 'text', 'json']) {
    const H = makeHandler(module, { isolateBytes: 2 ** 40, stats: true });
    const h = new H({}, {});
    const url = encodeURIComponent(`${base}?n=${size}`);
    const res = await h.fetch(new Request(`http://app/${route}?url=${url}&max=${64 * MiB}`, { signal: AbortSignal.timeout(60_000) }));
    const text = await res.text();
    const s = JSON.parse(res.headers.get('x-roc-stats'));
    const n = bodies.get(size).length;
    rows.push({ route, body: n, livePeak: s.livePeak, mem: s.mem, peakPerByte: +(s.livePeak / n).toFixed(2), memPerByte: +(s.mem / n).toFixed(2), out: text.slice(0, 60) });
  }
}
console.table(rows);
server.close();
