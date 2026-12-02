# The memory cost of a body read

The measurement of `research/design-notes/body-limit.md` (section 2): how much wasm memory a read of n bytes takes.

| File | What |
| --- | --- |
| `app.roc` | A Worker on the production platform: `Http.send_with!` of `?url=` with the limit `?max=`, then `/bytes` (nothing), `/text` (`Str.from_utf8`) or `/json` (`Json.parse` into a GitHub release list type) |
| `measure.mjs` | A local server of GitHub-like release lists (1 to 32 MiB), and one request for each size and route in a new instance, with the shim option `stats` (Node, no workerd) |

Run (the capped scope of the machine rules):

```sh
zig build                                         # the production host
roc build --opt=speed --target=wasm32 --no-cache --output=.tmp/out/body.wasm research/body-limit/app.roc
node research/body-limit/measure.mjs .tmp/out/body.wasm
```

Result (2026-12-02, nightly 2026-11-27, Node 26.7): the peak of live wasm bytes is 2.00 times the body for each route. The table is in the design note.
