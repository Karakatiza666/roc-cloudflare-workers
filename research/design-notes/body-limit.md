# Design note: the default limit of a read into wasm (MC11), release 0.0.12

State: built on the branch of this note (2026-12-02), for release 0.0.12. Rule: `MODULES.md` MC11. Measurements: `research/body-limit/` (`app.roc`, `measure.mjs`).

## 1. Problem

| # | Fact | Source |
| --- | --- | --- |
| P1 | Each typed read had the default limit 1 MiB (`Body.default_max`): `Http.send!`, the body reads, `Kv.get!`, `D1`, `Object.Self` SQL, `Ai.run!`, `Vectorize`. | `platform/Http.roc` 15-17 (0.0.11) |
| P2 | A GitHub release list with `per_page=100` is 1,426,684 bytes. `Http.send!` gave `Infra(TooLarge)`, and the reconcile of the Talon registry failed 297 times. The app did not log the error. | Registry report |
| P3 | One release with 71 assets is 128 KB. With 1000 assets it is about 1.8 MB. | Registry report |
| P4 | `send_with!(req, { max_bytes })` read more, but `res.json!()` after it applied 1 MiB again (C11: the limit applies to `Text` and `Bytes` too). There was no `json_with!` or `text_with!`. So a large JSON response needed `bytes_with!`, `Str.from_utf8` and `Json.parse` by hand. | `platform/Body.roc`, `PLAN.md` C11 |

## 2. Measured cost of a read

`research/body-limit/measure.mjs`: a production build (`research/body-limit/app.roc`, `--opt=speed`, nightly 2026-11-27) in Node with the shim option `stats`. A new instance for each row. The body is a GitHub-like release list. `livePeak`: the peak of live wasm heap bytes in the request. `mem`: the wasm memory after the request (it never gets smaller).

| Body (bytes) | Route | livePeak | livePeak / byte | mem | mem / byte |
| --- | --- | --- | --- | --- | --- |
| 1,052,695 | bytes, text, json | 2,114,816 | 2.01 | 4,259,840 | 4.05 |
| 4,222,507 | bytes, text, json | 8,447,232 | 2.00 | 10,551,296 | 2.50 |
| 8,457,444 | bytes, text, json | 16,917,760 | 2.00 | 19,070,976 | 2.25 |
| 16,944,751 | bytes, text, json | 33,891,584 | 2.00 | 35,979,264 | 2.12 |
| 33,928,411 | bytes, text, json | 67,863,808 | 2.00 | 69,926,912 | 2.06 |

The three routes have the same peak. `json` parses the text into `List({ tag_name, assets : List({ name, size, browser_download_url }) })`.

Where the bytes are (by the code, and the 2.00 above):

| Step | Memory | Size | When it is free |
| --- | --- | --- | --- |
| `pf.readUpTo` (JS) | The parts of the stream, then one `Uint8Array` (`concat`) | 2n at the peak, then n | JS GC |
| `writeResult` (JS to wasm) | The result block in wasm (`js_alloc`): the CBOR of the value | n | After the decode (`resultOf`, `host/host.zig`) |
| `cbor.decode` (host) | The Roc `List(U8)` of the `Bytes` (`Bytes.fromSlice`: a copy) | n | When Roc drops it |
| `Str.from_utf8` | No new block: the list becomes the `Str` | 0 | |
| `Json.parse` into a type | The fields that the type names | less than n (the block is free by then) | When Roc drops it |

So the two copies are the result block and the Roc list (2n), not the JSON parse.

The budget (`PLAN.md` 4, M3): the isolate has 128 MB. The shim keeps 48 MB for JS (`jsReserveBytes`). The wasm budget is 80 MB. A grow that does not fit is a clean 503 for the task that asked (M6), not a crash of the isolate. The JS part has no such guard.

| Limit | Wasm peak of one read | Part of the 80 MB wasm budget | JS peak of one read | Part of the 48 MB JS reserve |
| --- | --- | --- | --- | --- |
| 1 MiB | 2 MiB | 2.6 % | 2 MiB | 4 % |
| 8 MiB | 16 MiB | 21 % | 16 MiB | 35 % |
| 16 MiB | 32 MiB | 42 % | 32 MiB | 70 % |
| 32 MiB | 64 MiB | 84 % | 64 MiB | 140 % |

## 3. Options

| # | Option | Result | Why |
| --- | --- | --- | --- |
| O1 | Keep 1 MiB, each app uses `_with` | No | The fault of P2: an API page of normal size fails, and each app must know the limit before it fails. |
| O2 | One larger default for all reads (8 MiB) | No | A client picks the size of a request body. 5 requests of 8 MiB at the same time fill the wasm budget, and the wasm memory stays at that size. A small limit for client data is a defense. |
| O3 | Two defaults: data of a client 1 MiB, data that the app asked for 8 MiB | Yes | The app picks the URL, the key or the query, so it knows the size range. 8 MiB is 5.9 times the failed list of P2. One read takes 21 % of the wasm budget and 35 % of the JS reserve (table above). |
| O4 | Two defaults, with 16 or 32 MiB for data that the app asked for | No | The JS peak is 70 % or 140 % of the JS reserve. JS has no clean 503: the isolate would go over 128 MB. |
| O5 | `TooLarge({ limit, size })` | No | `TooLarge` is in 13 modules and in `Rpc.Infra`, which crosses as CBOR. Two modules that join at `?` with `TooLarge` and `TooLarge({ .. })` do not compile. So all would change: a break for each app that matches `TooLarge`, and a change of the RPC wire. The size is not known: the read stops at the limit, and a stream can have no `Content-Length`. The caller knows the limit (the default or its `max_bytes`). |
| O6 | `JSON.parse` in JS, then `pf.pack` to CBOR, then `Cbor.parse` in Roc | No | The JS object of a JSON text is some times larger than the text, and it is in the JS reserve, which has no guard. The type then needs `Cbor.Readable`, not `Json.Parseable` (other field rules). The 2 copies of section 2 are the block and the list, not the parse. |
| O7 | No copy: the host takes the result block as the Roc list | Later | It halves the wasm peak (2n to n). It changes the allocator (`adopt`, owner words, the sums of 12a) and the CBOR decoder of the host, so it needs the whole bench suite. A follow-up, after 0.0.12. |
| O8 | A JSON parse of a stream in Roc | Later | Roc `Json` has no stream parser. |
| O9 | `text_with!`, `json_with!` for `Body`, `Request` and `Response` | Yes | P4. The same shape as `bytes_with!` (`{ max_bytes : U64 }`). |
| O10 | No limit for a body that is in wasm already (change C11) | No | It removes the trap of P4 too, but it changes the rule of each body. O9 gives the same result with an explicit limit. |

## 4. Choice

| Item | 0.0.11 | 0.0.12 |
| --- | --- | --- |
| `Body.default_max` | 1 MiB, all reads | 1 MiB: the reads of a `Request`, of a `Body`, `chunk!`, `Tcp.read!` |
| `Body.default_max_upstream` | none | New: 8 MiB (8,388,608) |
| `Http.send!`, `get!`, `send_with!` with no `max_bytes` | 1 MiB | 8 MiB |
| `Response.text!`, `json!`, `bytes!` | 1 MiB | 8 MiB |
| `Kv.get!`, `get_with_metadata!` (and the `_with` forms with no `max_bytes`) | 1 MiB | 8 MiB |
| `D1` reads: `all!`, `all_tuples!`, `first!`, `rows!`, `batch!` (and `D1.Session`) | 1 MiB | 8 MiB |
| `Object.Self.sql!`, `sql_rows!`, `list!` | 1 MiB | 8 MiB |
| `Ai.run!` (and `run_with!` with no `max_bytes`) | 1 MiB | 8 MiB |
| `Vectorize.query!`, `get!` (and `query_with!` with no `max_bytes`) | 1 MiB | 8 MiB |
| `Request.text!`, `json!`, `bytes!`, `Body.text!`, `json!`, `bytes!`, `chunk!` | 1 MiB | 1 MiB (no change) |
| RPC replies (`Remote.rpc_max`) | 32 MiB | 32 MiB (no change) |
| Error | `TooLarge`, `Infra(TooLarge)` | The same (O5) |
| New functions | | `Body.text_with!`, `Body.json_with!`, `Request.text_with!`, `Request.json_with!`, `Response.text_with!`, `Response.json_with!`: `{ max_bytes : U64 }` |

## 5. Migration (apps of 0.0.11)

No change breaks the compile. Two behaviors change.

| Case | What the app does |
| --- | --- |
| The app wants 1 MiB for data that it asked for (a tight memory plan) | Use the `_with` form with `max_bytes: 1_048_576`: `Http.send_with!`, `res.bytes_with!`, `res.json_with!`, `kv.get_with!`, `db.all_with!`, `self.sql_with!`, `ai.run_with!`, `index.query_with!`. |
| The app used `send_with!` with a larger `max_bytes`, then `bytes_with!` and `Json.parse` by hand | Write `res.json_with!({ max_bytes })` with the same `max_bytes`. `res.json!()` keeps 8 MiB. |
| The app reads more than 8 MiB of data that it asked for | Use the `_with` forms, or keep the body a stream (`Http.open!`, `Body.chunk!`). |
| Request bodies | No change. Use `req.json_with!({ max_bytes })` for a larger body of a client. |

## 6. Open items

| # | Item |
| --- | --- |
| Q1 | A log line of the shim for each `TooLarge` of a read (M11 style), so that an app that drops the error still shows the cause. Not built: a client could fill the log with large requests. A line only for the reads of data that the app asked for needs a flag in `pf.readUpTo` and `pf.pack`. |
| Q2 | O7 (no copy of the result block): the wasm peak goes from 2n to n. |
| Q3 | `pf.readUpTo` could size one buffer from `Content-Length` and so hold n, not 2n, in JS. |
