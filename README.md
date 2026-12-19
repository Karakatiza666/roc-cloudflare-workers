# cloudflare-workers

A Roc platform for Cloudflare Workers. The app compiles to a wasm32 reactor. The host is in Zig. Effects (fetch, D1, R2, KV, Cache API, Durable Object SQL) are direct-style hosted functions that wait on JS promises through JSPI.

Status: phases A and B are built (`PLAN.md`). The release files are made by `scripts/bundle.sh` and published by `.github/workflows/release.yml` (`PLAN.md` 11). The latest release is 0.0.13: see "Changes in 0.0.13".

| Document | Content |
| --- | --- |
| `API.md` | The app API: events, `Js` values, programs, the contract |
| `MODULES.md` | Each platform module: what it does, its errors, its limits |
| `PLAN.md` | The build plan, the status of each step, the measurements |
| `examples/hello/` | A Worker project that uses a release |
| `talon.toml` | The scripts of the examples (`tln run hello`) |

## What a release has

Each release (tag `X.Y.Z`) has 1 file. The platform and the shim have the same version, because they are in the same file.

| File | Use |
| --- | --- |
| `<hash>.tar.zst` | The platform bundle. It goes in the header of the app. It has the Roc modules, `LICENSE`, the production host `targets/wasm32/host.wasm`, and the JS shim in `js/` (`index.js` and the other `*.js` files: `makeHandler`, `objectClass`, `entrypointClass`; `cli.mjs`: the command `sync`; `cfw.json`; `template/`). The packages `http` (roc-lang/http 2.0.0) and `cbor` (roc-cbor 0.6.1) stay URLs in the platform header: Roc downloads them. |

There is no npm package and no `package.json` in a project. The release notes have the URL. The URL of the latest release:

| Release | URL for the app header | Built with |
| --- | --- | --- |
| 0.0.13 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.13/Azj1xPoWJ9diRSuaPwhchcx1M1sHxtnbaH8M1CYam3NV.tar.zst` | `nightly-2026-12-18-7727458` |
| 0.0.12 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.12/DPWcTDdBdS1dqpjHiMJnu1GkneuUJDpiBBuLVTQQCurq.tar.zst` | `nightly-2026-11-27-f79ae91` |
| 0.0.11 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.11/5eJ6TM5UEB8cNyEx2CJJpcZWnuU5V3uWzbZxv7B85vvb.tar.zst` | `nightly-2026-11-27-f79ae91` |
| 0.0.10 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.10/Dfyn36P4a9t8519ZVXDkHrmvXA9cbzrjkN4YHJuVfkGd.tar.zst` | `nightly-2026-11-06-34f137a` |
| 0.0.9 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.9/HxEw3vEufHwg2oQesjY4jExSRb6iejCVUQqzHY56Lq1w.tar.zst` | `nightly-2026-11-06-34f137a` |
| 0.0.8 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.8/DDDLMRuP5Qxi8pcCWbP7AHg5gmrmGTRN1jWqDjbfEbSe.tar.zst` | `nightly-2026-11-06-34f137a` |
| 0.0.7 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.7/H2XzG4R2kci1kL4iVzvjx4CF1ohs1XYv1CMHjZzJ5TTi.tar.zst` | `nightly-2026-11-04-2622062` |
| 0.0.6 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.6/HgUugW5V5QQbmrjdjkRhjiZ8B9D9gzpEkSwdojqJcW4p.tar.zst` | `nightly-2026-11-03-34bd006` |
| 0.0.5 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.5/7cJKFdsThj1QcGDftbB9pJVyLNJuMx5SgWXyVf5Te48k.tar.zst` | `nightly-2026-11-01-48d3369` |
| 0.0.4 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.4/AuZxUqJVSbVSbPX9EUhBGLVqgS3yZUE7ZC5VC2EqSeUk.tar.zst` | `nightly-2026-11-01-48d3369` |
| 0.0.3 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.3/Bup7G6Xgk53Bot1YY9AKQP9e73JVGbWqUyqD24taUYRv.tar.zst` | `nightly-2026-10-31-f7bef6b` |
| 0.0.2 | `https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/0.0.2/f352LLRKJCZ4JJVEocp3H9e4e6Sxa6Ym5CxZ1GZCpfd.tar.zst` | `nightly-2026-10-31-f7bef6b` |

Use the release URL. `dist/` of this repository is a local build of `scripts/bundle.sh` (gitignored). Its hash is not the hash of the release, so do not take a URL or a file from `dist/`.

## Changes in 0.0.13

0.0.13 moves the platform to Roc `nightly-2026-12-18-7727458` and roc-cbor 0.6.1. The API, the stored bytes and `min_nightly` (2026-11-27) do not change.

| Item | Breaking? | Rule |
| --- | --- | --- |
| Roc nightly 2026-12-18 (7727458) | No | The release build uses `nightly-2026-12-18-7727458`. `min_nightly` of `js/cfw.json` stays `nightly-2026-11-27-f79ae91`: the conformance app builds and passes with 11-27, 12-16 and 12-18 (see "Supported nightlies"). |
| 0 warnings with the newer nightlies | No | From nightly 2026-12-13 the compiler warns "duplicate definition" when a local name or an argument has the name of a top-level definition of the same file, and `roc build` exits with 2. 0.0.12 gives these warnings, some of them in roc-cbor 0.6.0. The builds of the platform, the examples and the conformance app now give 0 warnings (exit 0). |
| roc-cbor 0.6.0 to 0.6.1 | Only for an app that adds roc-cbor | 0.6.1 only renames local names. An app that adds the roc-cbor URL too moves to the 0.6.1 URL (`examples/hello/with_cbor.roc`): the types of two versions are different types. |
| Smaller and faster builds | No | This comes from the compiler. With 12-18 a small app builds in about 10 s and the conformance app in 1 min (11-27: 30 s to 6 min). The wasm is smaller: `bench/app.roc` 0.72 MB (1.34 MB with 11-27), the conformance app 10.7 MB (14.4 MB). |
| Depth of a recursion | No | The frames on the wasm stack are smaller with 12-18, so a very deep recursion can end at the native stack of V8 ("Maximum call stack size exceeded") before the 1 MiB wasm stack ends. The request traps and the other requests continue, as before. |

## Changes in 0.0.12

0.0.12 has two default limits for a read into wasm memory (`MODULES.md` MC11, `research/design-notes/body-limit.md`). No change breaks the compile. The rows marked "Behavior" change what an app gets at run time.

| Item | Breaking? | Rule | What the app author does |
| --- | --- | --- | --- |
| `Body.default_max_upstream` (8 MiB) for data that the app asked for | Behavior | `Http.send!`, `get!`, `send_with!` with no `max_bytes`, `Response.text!`, `json!`, `bytes!`, `Kv.get!`, `get_with_metadata!`, the `D1` reads, `Object.Self.sql!`, `sql_rows!`, `list!`, `Ai.run!`, `Vectorize.query!` and `get!` read to 8 MiB, not 1 MiB. A GitHub release list of 1.4 MB was `Infra(TooLarge)` in 0.0.11. A read of n bytes takes 2n of wasm memory at its peak (measured), so one read of 8 MiB takes 16 MiB of the 80 MB wasm budget. | Nothing. To keep 1 MiB, use the `_with` form with `max_bytes: 1_048_576`. |
| `Body.default_max` stays 1 MiB for data of a client | No | `Request.text!`, `json!`, `bytes!`, `Body.text!`, `json!`, `bytes!`, `chunk!`, `Tcp.read!`. A client picks the size of its body. | Nothing. |
| `text_with!`, `json_with!` | No (new) | `Body`, `Request` and `Response` have `text_with!` and `json_with!` with `{ max_bytes : U64 }`, as `bytes_with!`. | After `Http.send_with!` with a `max_bytes` above 8 MiB, read with `res.json_with!({ max_bytes })` and the same value: `res.json!()` keeps 8 MiB. |
| `TooLarge` | No | The tag stays `TooLarge` (in `Infra` for the reads of data that the app asked for), with no payload: it is in 13 modules and in `Rpc.Infra`. | Log the error of a read: `Str.inspect(e)` shows `Infra(TooLarge)`. |

## Changes in 0.0.11

0.0.11 moves the platform to Roc `nightly-2026-11-27-f79ae91` and roc-cbor 0.6.0. Older nightlies are not supported (`min_nightly` is the same nightly). Breaking changes are marked BREAKING in the first column.

| Item | Breaking? | Rule |
| --- | --- | --- |
| Roc nightly 2026-11-27 (f79ae91) | BREAKING | The release build and `min_nightly` of `js/cfw.json` are `nightly-2026-11-27-f79ae91`. The platform does not compile with the nightlies before 2026-11-14 (the codec protocol changed), and the nightlies from 2026-11-07 to 2026-11-26 were not checked. `sync --check` fails for a `roc:` pin older than 2026-11-27: move the pin (`tln upgrade roc`). |
| roc-cbor 0.5.0 to 0.6.0 | BREAKING | The platform header has the roc-cbor 0.6.0 URL. An app that adds the roc-cbor URL too moves to the 0.6.0 URL (`examples/hello/with_cbor.roc`). The bytes that are read and written do not change. |
| `Cbor.Readable` has no type argument; `Cbor.Error` | BREAKING | `where [a.Cbor.Readable]`, not `Readable(errs)`. `Cbor.Error` is `[InvalidCbor(U64), MissingRequiredField(Str)]`. `Cbor.parse`, `parse_camel`, `parse_with` and `parse_legacy` give it (a closed union). A custom `parser_for` gives `Cbor.Error`, not `[InvalidCbor(U64)]`. |
| `Json.Parseable` has a closed error | BREAKING for a `where` clause | From nightly 2026-11-14 the format owns the error type of a derived parser. A wrapper of `Body.json!`, `Kv.json` and the other JSON reads writes `where [a.Json.Parseable([InvalidJson(Str)])]`, not `[InvalidJson(Str), ..errs]`. |
| Nested types at the top level of their file | No | Nightly 2026-11-27 warns "duplicate definition" when a member of a nested type has the name of a member of the type around it (`D1.Session.all` and `D1.all`). The platform now declares these types at the top level of their file, with an alias in the block: `D1.Session`, `D1.Result`, `Kv.Cell`, `Sql.Null`, `Sql.OrNull`, `Sql.Blob`, `Rpc.Iface`, `Id64.Web` and `Worker.Scheduled`. The names in app code and every member name do not change. A compiler message shows the name of the file-level type: `D1Session`, `D1Result`, `KvCell`, `SqlNull`, `SqlOrNull`, `SqlBlob`, `RpcIface`, `Id64Web`, `WorkerScheduled`. The builds of the platform, the examples and the conformance app give 0 warnings (exit 0). |
| Gap: the error type of an Rpc handler with no annotation | No (a gap in the compiler) | With this nightly, `method.on(handler!)` does not check the error type of a handler that has no annotation: a handler of `Rpc(Room, {}, U64, [StillOpen])` that gives `Err(Busy)` compiles, and the caller reads a tag that its `err` does not have. Annotate each Rpc handler (`close_out! : Object.Self, {} => Try(U64, [StillOpen])`) to keep the check. Cause and repro: `research/nightly-1127/rpc-handler-err.md`. |
| Build time | No | A `roc build --opt=speed` of an app takes 30 s to 6 min with this nightly (the conformance app: 6 min on a loaded machine). The 0.0.10 build took about 12 s for each app. |
| Platform internals for the compiler | No | `Worker.TraceItem` has a parser by hand (the derived parser of `Request.Cf` did not finish in the compiler), and `Rpc.reply_of` reads the head of the reply by hand (the derived parse crashed the compiler). The API and the bytes do not change (`research/nightly-1127/README.md`). |
| No `minimum_memory` in the header | No | The compiler refuses `minimum_memory: 0` from 2026-11-25. With no field, the linker sizes the memory as before. |
| The host is not PIC | No | With this nightly a `--opt=dev` build refused the PIC host ("InvalidSection"). `build.zig` builds the host with `.pic = false`. Speed, size and dev builds work, and the speed and size builds keep the stack-first layout. |

## Changes in 0.0.10

Breaking changes are marked BREAKING in the first column. Data and code of 0.0.9 need work for each of them.

| Item | Breaking? | Rule |
| --- | --- | --- |
| roc-cbor 0.5.0 (strict reads, new format) | BREAKING | The platform header moves from roc-cbor 0.2.3 to roc-cbor 0.5.0. The reads are strict. Some bytes that 0.0.9 wrote do not read. |
| Migration of stored data from 0.0.9 | BREAKING | Run `Object.Cell.migrate!` and `Object.Attachment.migrate!` once after the deploy (`MODULES.md` 1, "Migration of stored data"). |
| `List(U8)` writes a byte string | BREAKING | JS gets a `Uint8Array`, not an `Array`. |
| A bare `List(U8)` as SQL parameters | BREAKING | `BadParam`. Use `Sql.blob(b)`. |
| `null` from JS means "no field" | BREAKING for a type that needs `null` | On the paths with `Cbor.js_values`, a `null` field is no key. |
| `Cbor.State`, custom `encoder_for` | BREAKING for a custom codec | `Cbor.Writer` replaces the old writer type. |
| 128-bit numbers in JS | No | `U128` and `I128` are CBOR integers and bignums. JS gets a `BigInt`. |
| Base64 bytes on JSON paths | No | `Queue.json` and the metadata of `Kv.put_with!` write bytes as base64 text. |
| `Sql.Blob` | No | `Sql.blob(b)` is its own type (CBOR tag 64). |
| Stack flag for `--opt=dev` | No | Add `--wasm-stack-size=2097152` (2 MiB) to a dev build. Speed and size builds keep 1 MiB from the header. |
| Template: `/fetch` gets one fixed URL | No | The `main.roc` of `roc-cfw init` had `/fetch?url=U`, which fetched any URL of the client (an open fetch relay on a public URL). It now fetches `page_url`. A project made from an older template: remove the route or fix its URL. `examples/hello` keeps the open form for the repo tests only. |
| `sync` | No | A `wrangler.json(c)` gets the parts to add as JSON. A raw `event!` app with `triggers.crons` gets a note, not `wrong`. A config with `[env.<name>]` tables gets a note: `sync` checks only the top level, and Wrangler does not copy bindings into an environment. A trailing comma in a string of a JSONC config stays. |
| `on_trap` errors at load | No | The text names the Roc field `crashed` (`on_trap.crashed.status`), not `crash`. |

The platform header moves from roc-cbor 0.2.3 to roc-cbor 0.5.0. The reads are strict now, and each module reads with the leniencies of its source (`MODULES.md` 1, "Null in a record"). Data of 0.0.9 that the app stores needs a migration once (`MODULES.md` 1, "Migration of stored data").

| Change | In 0.0.9 | In 0.0.10 | What the app author does |
| --- | --- | --- | --- |
| `List(U8)` writes a byte string | An array of integers: JS got an `Array`. | A CBOR byte string: JS gets a `Uint8Array` (an RPC callee, a `Queue.v8` consumer). `Cbor.U8Array` (`Cbor.u8_array(list)`) writes an array of integers. | A JS peer that needs an `Array` of numbers (Workers AI `image`, `audio`) gets a `Cbor.U8Array` field. |
| A bare `List(U8)` as SQL parameters | A list of integer parameters (`db.rows!(sql, bytes)` bound each byte). | `BadParam`: a `List(U8)` is a plain byte string, and JS cannot tell it from a list of integer parameters. `Sql.blob(b)` is its own type, `Sql.Blob` (CBOR tag 64 round a byte string), and a bare `Sql.blob(b)` binds as one blob. A byte string item of a list or a tuple is a blob. | Write `Sql.blob(b)` for one blob, a tuple for parameters. A BLOB column reads into a `Sql.Blob` field, a `List(U8)` field or a `Cbor.Bytes` field. |
| `Err(Null)` in a record writes `null` | No key: a `Try(a, [Null])` field read it back as `MissingRequiredField`. | `null`. Cells, attachments and `Memo` values read it back as `Err(Null)` (strict). RPC, queue messages and `Ai.run!` results read a `null` field as no key (`Cbor.js_values`). | On RPC and queue types keep `x ?: a` or `Try(a, [Missing])` for a field that can be empty. |
| Values from JS (`Cbor.js_values`) | `undefined` read as `null`, and a `null` field as no key, on each path (roc-cbor 0.2.2). | The same, but only where the value comes from JS: an RPC argument and reply, a `Queue.json` and `Queue.v8` message, an `Ai.run!` result. Elsewhere `undefined` is an error and `null` goes to the field. | Nothing for RPC and queues. |
| The strict reader | A `Bool` read 0 and 1, a float read as an integer, padded heads read. | A `Bool` reads `false` and `true`. D1 and object SQL rows keep the SQL rules (`Cbor.sql_rows`: 0 and 1, NULL, BLOB arrays). | A `Cbor.parse` of the app that reads JS data adds `{ allow: [..] }` (`Cbor.Leniency`). |
| `U128`, `I128` | No CBOR codec: a `U128` SQL parameter did not compile. | CBOR integers, bignums (tags 2, 3) above 64 bits. `js/cbor.js` reads and writes a bignum as a `BigInt` (-2^127 to 2^128 - 1). A SQL parameter outside I64 is `BadParam` (D1 takes no `BigInt`). | Nothing. |
| JSON forms of `Queue.json` and KV metadata (`pf.plain`) | A `BigInt` made `QueueErr` (`JSON.stringify` throws). A `Uint8Array` was not possible (a `List(U8)` was an array). | A `BigInt` is decimal text, and the read takes it (`IntFromText`, up to 39 digits: a `U128` and an `I128` read back). Bytes are base64 text, and the read takes it (`BytesFromBase64`). | Nothing to avoid: both round-trip (roc-cbor 0.5.0). |
| Migration from 0.0.9 | | `Cbor.legacy_0_2`, `Cbor.parse_legacy`, `Object.Cell.migrate!`, `Object.Attachment.migrate!`, `Kv.Metadata.parse_legacy`, `Queue.legacy_0_2`. No lenient read stays in the platform. | Run the migration of `MODULES.md` 1 once after the deploy. |
| Stack size of a `--opt=dev` build | The header has 1 MiB. A dev build of a value nested 50 levels deep trapped. | A dev build takes `--wasm-stack-size=2097152` (2 MiB; `compat/dev-stack-size`, "Stack size" below). Speed and size builds keep 1 MiB. | Add the flag to the `roc build --opt=dev` step. |
| `Cbor.State`, custom codecs | `Cbor.State`; `encoder_for` gave a `List(U8)`. | `Cbor.Reader` (`Cbor.State` stays as its alias). `encoder_for : Cbor.Format -> (T, Cbor.Writer -> Try(Cbor.Writer, err))`. The options `int_from_text` and `dec_from_text` are `{ allow: [IntFromText] }` and `{ allow: [DecFromText] }`. | Change a custom `encoder_for` to `Cbor.Writer` (the roc-cbor 0.5.0 migration table). |

## Changes in 0.0.9

| Change | In 0.0.8 | In 0.0.9 | What the app author does |
| --- | --- | --- | --- |
| Allocator size classes (`hostlib/alloc.zig`) | 13 size classes (16 to 2048 bytes). A block above 2048 bytes had no class of its own (a large block). | 25 classes (16 to 8192 bytes, with 1360 new, and 384 and 768 removed). A block of 2049 to 8192 bytes is in a 1 KB span class (3072 to 8192 in 1 KB steps), owned by one task. The Roc code and the API do not change. When most blocks are 200 B to 8 KB, the wasm memory is up to 17 % less. In the Talon registry bench, the instructions for each request are 0.3 to 4.3 % fewer. The allocator is also faster for small blocks (the paths of `alloc` and `free`). | Nothing. Rebuild the app. |
| Option `stats` of `makeHandler`: the response header `x-roc-stats` | No allocator numbers for a request. | `makeHandler(module, { stats: true })` sets `x-roc-stats` on each `fetch` response: `allocs`, `frees`, `reallocs`, `bytes`, `livePeak`, `liveEnd`, `mem`, `grows`, `ms`, `served`, `ageMs`, `inst`, `cross` (crossings between JS and wasm) and `xbytes` (their bytes). Off by default: with the option off, there is no wrapper and no header. The option needs a host with the exports `alloc_stat` and `alloc_window`: build the app again with 0.0.9. | Nothing, unless you want the numbers. For tests and benches only: the header is a diagnostic, and its fields can change (`research/alloc/README.md` 6). |
| Option `trace` of `makeHandler` and `Handler.takeTrace` | No allocator trace. | A trace host (`zig build -Dtrace=true`) with `makeHandler(module, { trace })`: `trace` is a function that gets the records of each event, and `Handler.takeTrace()` gives the records since the last call. A release host with the option `trace`, or a trace host without it, throws at `makeHandler`. | Nothing. This is for allocator research (`research/alloc/README.md` 6). Do not use a trace host in production. |

## Changes in 0.0.8

| Change | In 0.0.7 | In 0.0.8 | What the app author does |
| --- | --- | --- | --- |
| Code size of `roc_event` (`Worker.event!`) | The arm `Fetch(_) \| Scheduled(_) \| Queue(_) \| Email(_) \| Tail(_) \| Other(_) => own!(ev)` is an or-pattern. The compiler writes the body of such an arm once for each alternative, so the whole `fetch!` path of the app was in `roc_event` 6 times. In the Talon registry, `roc_event` was 1.2 MB of wasm, and V8 used 27 ms to compile it at the first event of an isolate (compiler issue roc-lang/roc#12903). | The arm is `_ => own!(ev)`, after the arms `Rpc`, `EntrypointFetch`, `Object` and `Manifest`. The app's code is in `roc_event` one time. | Nothing. Rebuild the app. |

## Changes in 0.0.7

| Change | In 0.0.6 | In 0.0.7 | What the app author does |
| --- | --- | --- | --- |
| The check of `Worker.new bindings` | At load, with the `env` of `cloudflare:workers` at global scope, and again at the first event. `wrangler deploy` of an app with a D1 binding failed (code 10021, "env has no DB"): in the upload validation, that `env` does not have the bindings of the config (bug). | At the first event of each `env` only. A binding that is not in `env` fails each event with the same text. | Nothing. |

## Changes in 0.0.6

| Change | In 0.0.5 | In 0.0.6 | What the app author does |
| --- | --- | --- | --- |
| `startApp`: `delaySeconds` in `res.calls` and `app.calls()` | The record had it, but the grouped view dropped it (bug). | Each field of a call record is in `list`. | Nothing. |
| `app.now` | A value copied at the start (bug): it did not follow `setNow` or `advance`. | A getter: the clock of the isolate, or `null` for real time. | Nothing. |
| D1 seeds | One round trip for each statement. | One batch for each seed text: `reset()` with 101 seed statements takes 123 ms, not 418 ms. A failed batch runs again one statement at a time, for the error. | Nothing. |
| Docs: the result of `app.queue` | The fields were not given. | The shape of `retryBatch`, `explicitAcks` and `retryMessages`, with `delaySeconds` of a retry. | A test can check the delay of a retry. |
| Docs: queue consumers in a test | Not said. | "Testing an app", Bindings: with no `queues.consumers`, the Worker consumes its own sends; `consumers = []` stops that. | Add `consumers = []` to a test config that checks only `calls`. |

## Changes in 0.0.5

| Change | In 0.0.4 | In 0.0.5 | What the app author does |
| --- | --- | --- | --- |
| `startApp`: `delaySeconds` of a queue send in `calls` | A queue send record had the body and the content type, not the delay. | `delaySeconds` is kept when the call gives it: on a `send`, on each message of a `sendBatch`, and on the batch options. | A test can check the delay of a send. |

The Roc API and the ABI do not change.

## Changes in 0.0.4

| Change | In 0.0.3 | In 0.0.4 | What the app author does |
| --- | --- | --- | --- |
| `startApp`: a local form for rate limit bindings | A rate limit binding had no local form. `startApp` refused the app unless the test gave the binding in `services`, `bindings` or `hooks`. | Miniflare makes each declared rate limit binding. The limit comes from the option `ratelimits: { NAME: { limit, period } }`, else from `[[ratelimits]]` or `unsafe.bindings` in the config, else 100 in 60 s. `app.reset()` also clears the counters ("Testing an app"). | Remove a hooks module or a `services` entry that only made a fake rate limiter. |
| `startApp`: the body of a queue send in `calls` | A queue `send` or `sendBatch` call had no body. | A `send` call has `body` (`bytes`, `size`, the decoded `value`) and `contentType`. A `sendBatch` call has `bodies`. At most 4096 bytes are kept. | A test can check what a send carried. |
| Docs: the `Memo` expiry edge | Not in `MODULES.md` 9. | A value pinned at time t expires when the clock is t + `max_age_ms` or later (age >= max). | An app rule "older than max" (age > max) is 1 ms later than the `Memo`. |

The Roc API and the ABI do not change. An app built for 0.0.3 works with 0.0.4.

## Changes in 0.0.3

| Change | In 0.0.2 | In 0.0.3 | What the app author does |
| --- | --- | --- | --- |
| One clock: the `makeHandler` option `now` | `now` drove only the task deadlines, `graceMs` and the pin expiry (`Memo`, `Js.pin!`). `Time.now_ms!`, `Io.timeout_at` and `set_alarm_in!` read `Date.now()`. A test had to set `Date.now` and `now` both. | `now` (default `Date.now`) drives `Time.now_ms!`, `Memo` and pin expiry, the task deadlines, `graceMs`, `Io.timeout_at` and `Object.Self.set_alarm_in!`. Timers stay real: `Time.sleep`, `Io.timeout` and the deadline timer wait real ms. A cron `time_ms` comes from the event (`MODULES.md` 11, "The clock"). | Nothing in production (`now` unset is `Date.now`). A test sets only `now`, and can remove an override of `Date.now`. |
| A minimum nightly: `min_nightly` in `js/cfw.json`, checked by `sync` | No supported range. The README named some nightlies that work. | `js/cfw.json` is `{ "api": 1, "min_nightly": "nightly-2026-10-19-601b54c" }`. `sync` prints a block `Roc nightly (app.wasm):`. A wasm with the stack exports of 2026-10-28 and later is `ok`. Else the `roc:` pin of the app header: older than `min_nightly` is `warn` (exit 0, exit 1 with `--check`). No pin: a `note` ("Supported nightlies"). | Build with a nightly from the table "Supported nightlies". A CI step `sync --check` fails for a `roc:` pin older than 2026-10-19: move the pin (`tln upgrade roc`). `roc-cfw` 0.0.1 reads only `api` of `cfw.json`, so it works with the new key. |
| Docs: the release URL, limits, tests (`README.md` "What a release has", "Limits and known behavior", "Testing an app"; `MODULES.md` 1, 5.1, 11; `API.md` 10.1; `js/template/talon.toml`) | The README had no literal release URL. The window limit of `ZstdStream` (8 MiB), the 30 s after the response, tar, and the facts of workerd, local D1 and Node for tests were not in the docs, or only in a doc comment. | The 0.0.2 URL and the note that `dist/` is a local build with another hash. The limits table. roc-tar 0.0.1 for tar. The `ok-exit = [2]` form of Talon after 0.0.1 for a build with warnings (a comment in the template). | Take the platform URL from the release, never from `dist/`. |
| Fixed responses of a trap: `Worker.new({ on_trap })` | A trap of `fetch` gave `trap <error>` as `text/plain` (500, or 503 for OOM, a shed, a cancel), and `Err` gave 500 with no body. The app could not give its own form (for example `application/problem+json`), and the wasm error text went to each client. No 503 had `retry-after`. | `on_trap : Worker.OnTrap` gives a fixed response (`Worker.Fixed`: status 400 to 599, headers, body) for each cause (`crashed`, `alarm`, `cpu`, `oom`, `shed`, `deadline`, `cancelled`, `event`, `failed`), with a required `default`. It is in the manifest; `makeHandler` checks it at load (at most 16 headers, a value of 1,024 bytes, a body of 4,096 bytes, no `content-length` or `set-cookie`). The shim sends a new copy with no Roc code. It applies to the `fetch` of the Worker, of an object class and of a named entry point. `sync` prints it. A 503 of a shed or OOM now has `retry-after: 1` (`ceil(graceMs / 1000)`), also with no `on_trap`. The status and the body of each other response do not change (`MODULES.md` 3, `API.md` 10.3). | Nothing. To answer in your own form, add `on_trap: { default: ..., ... }` as a literal in the call of `Worker.new`. A client that reads `retry-after` waits 1 s after a shed or OOM. |
| Repeated query parameters: `Request.query_all`, `Request.query_pairs` | Only `query`: the first value of a name. A route with `?short=a&short=b` parsed the URL itself. `query` kept an empty part (`&&`) as a pair, gave the raw text for invalid UTF-8 (`%FF`), and started the query at a `?` after the `#`. | `query_all : Request, Str -> List(Str)` (each value, in order) and `query_pairs : Request -> List((Str, Str))` (each pair, in order). All three parse as `URLSearchParams` (application/x-www-form-urlencoded, WHATWG URL): an empty part is skipped, invalid UTF-8 is U+FFFD, the query ends at the first `#`. `query` is the first value of `query_all` (`MODULES.md` 4, "Query parameters"). | Replace a parse of the URL with `req.query_all(name)`. Breaking, 4 edge cases of `query`: (1) an empty part (`?a&&b`) is skipped, so `query("")` is `NotFound`: remove code that read the empty name from `&&`. (2) Invalid UTF-8 (`%FF`) is U+FFFD, not the raw text `"%FF"`: code that matched the raw text matches U+FFFD. (3) A `?` after `#` is in the fragment: a URL like `https://x/p#f?a=1` has no pairs, so read the query before the fragment. (4) A tab, LF or CR in the query of a URL that the app made is removed: do not look for them. Other apps change nothing. |
| `Body.chunk!` fills a chunk to 64 KiB; `Body.chunk_with!` | `chunk!` gave each part of the JS stream: about 4 KiB in workerd, so 28,766 crossings for 110 MB. | `chunk!` adds the next parts that are ready (they complete before a timer of 0 ms) to 64 KiB (`Body.default_fill`). The first part is the only wait, so a slow stream still gives each part when it comes. `chunk_with!(body, { fill_bytes ?: U64, max_bytes ?: U64 })` sets the target and the limit. 110 MB of a Miniflare `fetch` body: 1,760 crossings and 392 ms, it was 28,161 and 1,472 ms (`MODULES.md` 4, "Chunks"). `pass_through!`, `Body.writer!` and WebSocket do not change. | Nothing. Code that needs each part at once (a proxy that writes each part on) uses `chunk_with!(body, { fill_bytes: 1 })`. Code that counted on chunks of about 4 KiB gets larger chunks (at most `default_max`). |
| Docs: `Worker.new({ fetch! })` with one handler | Only a short note in `MODULES.md` 3. | `MODULES.md` 2 shows the error text ("This argument has the type: `Request => Try(Response, _a)`") and the fix `Worker.new({ fetch!: fetch! })`. `{ fetch! }` with one name is a block in Roc, not a record: a language rule, no platform change. | Write `{ fetch!: fetch! }` (or `{ fetch!, }`). |
| zstd: a faster decoder, `ZstdStream.feed!` | `Native` decoded zstd with `std.compress.zstd`: about 40 MB of output per second (basic-cli 0.26.0, 83 MB: 1.9 s of CPU in Node, 2.3 s in workerd). 274 KB of stack for each op. The frame checksum was not checked. One push gave all the output of its chunk: a chunk with a high ratio (a long run of zeros) could pass the 16 MiB push limit. | A pure Zig port of the libzstd 1.5.7 decoder (`hostlib/zstd/`, ReleaseSafe): 470 to 1,000 MB/s (the same file: 0.1 s in Node, 0.18 s in workerd). 6 KB of stack (the reserve is 32 KB, was 300 KB). A wrong frame checksum is `BadFrame`. New: `Native.ZstdStream.feed!(stream, chunk, max_bytes)` gives the output of a chunk in parts of at most `max_bytes` (`{ out, more }`). The API, the window limit, the error tags and the handles are the same. Some damaged frames give other answers (`research/zstd-speed/README.md` 4). | Nothing. For archives from the network, use `feed!` in place of `push!` (call it again with an empty chunk while `more` is `Bool.True`), so a high ratio chunk does not give `OutputLimit`. |
| The test helper: `js/test.mjs` (`startApp`) and `js/test-entry.js`, `"test": 1` in `js/cfw.json` | Each app wrote its own Miniflare harness (the module list, the clock control, the binding counts, the traps of "Testing an app"). | `startApp` of `.roc-cfw/test.mjs` ("Testing an app"). `js/cfw.json` is `{ "api": 1, "test": 1, "min_nightly": ... }`. `roc-cfw` 0.0.1 reads only `api`, and copies both files with the rest of `js/` (checked with 0.0.1). | Replace a harness with `startApp`. Install `wrangler` (or `miniflare`) for the tests. |
| The shim option `wrapEnv` | No supported hook to count or wrap a binding. A subclass of the class of `makeHandler` that replaced `this.env` worked only for `fetch`, `scheduled` and `queue` of the default export. | `makeHandler(app, { wrapEnv: (env, info) => env })`: once per event of each kind (`Fetch`, `Scheduled`, `Queue`, `Email`, `Tail`, `Rpc`, `Init`, `Alarm`, `Socket`, `Other`), after the binding check of the raw `env`. Its result is the root `env` of the task. `info`: `{ kind, name, event }` (`MODULES.md` 3, "The option wrapEnv"). | Nothing. A test uses it through `startApp({ count, hooks })`. |
| `Memo`: a value that does not parse back is logged | A `Memo` value whose type does not round-trip through CBOR (or a `List(U8)` in a `--opt=dev` build with roc-cbor 0.2.2) was pinned, failed its read at each `get!`, and loaded again with no error and no log line, as a pin of an older type after a deploy does (Talon slice 108b: 3 and 12 JWKS loads where 1 was expected). | At a miss, `get!` parses the bytes that it wrote. A value that does not parse back is not pinned, and the shim logs one line for each name in the isolate: `Memo "<name>": the value of load! does not parse back from its CBOR form (InvalidCbor(42) at keys[0].material.Rsa.e[0]). ...`. A pin of an older type still loads again with no log line. Cost: one `Cbor.parse` for each run of the loader (`MODULES.md` 9). | Nothing. If the line shows, change the type (for example `Try(a, [Missing])` in place of `Try(a, [Null])` in a record), or build with `--opt=speed`. |
| roc-cbor 0.2.3 (the `cbor` URL of the platform header) | roc-cbor 0.2.2 read each integer through an `I128`. In a `--opt=dev` build the wasm32 backend narrows an `I128` to `U8`, `U16`, `I8` or `I16` wrongly (roc-lang/roc#12782), so a `List(U8)`, a BLOB into `List(U8)` or `Cbor.Bytes`, and a `Memo` value with a `List(U8)` did not read in a dev build. | roc-cbor 0.2.3 reads small integer types through an `I64`. The platform reads are right in `--opt=dev`, `--opt=speed` and `--opt=size`. Other reads and writes do not change. | An app with the roc-cbor URL in its header (`examples/hello/with_cbor.roc`) moves to the 0.2.3 URL, so the types stay the same. Your own code that calls `I128.to_u8_try` (or `to_u16_try`, `to_i8_try`, `to_i16_try`) is still wrong in a dev build: convert through `I64`. |

## Changes in 0.0.2

0.0.2 has 5 changes that can break an app of 0.0.1 (the first 4 rows and the WebSocket row), one change that only removes an error (row 5), and a note about the Roc nightly 2026-10-26 (the last row). The rest of the changes since 0.0.1 are in CI and in test scripts (`ci.yml`, `scripts/test_bundle.sh`). They do not change the platform.

| Change | In 0.0.1 | In 0.0.2 | What the app author does |
| --- | --- | --- | --- |
| The type `R2.Range` is `R2.ByteRange` | `R2.Range` shadows a builtin type of Roc nightly 2026-10-26 and later. `roc build` prints a warning and exits with code 2, so `tln run build` stops. | `R2.ByteRange`. The values are the same: `From({ offset_bytes, length_bytes })` and `Suffix(n)`. | Write `R2.ByteRange` where the app names the type (`{ range ?: R2.ByteRange }`). An app that only writes the values changes nothing. |
| SQL rows: NULL and `Bool` (roc-cbor 0.2.2) | A NULL read only into a `Try(a, [Null])` field. A `Bool` field was `BadData`. | In a record, a NULL is the same as no key. An optional field `x ?: a` is absent. A `x : Try(a, [Missing])` field is `Err(Missing)`. A required field, also `x : Try(a, [Null])`, is `BadData("column x: missing or NULL, read a nullable column into x ?: a or Try(a, [Missing])")`. A `Bool` field reads 0 and 1. In a tuple (`all_tuples!`) a NULL still reads only into a `Try(a, [Null])` item. | Read a nullable column into `x ?: a` or `x : Try(a, [Missing])`. A `Bool` field now reads a boolean column. Code that matched the old `BadData` texts changes. |
| A record that crosses as CBOR has no `Try(a, [Null])` field | `Err(Null)` and `Sql.null` in a record field wrote `null`, and a `Try(a, [Null])` field read it back. | The writer writes no key for them. A `Try(a, [Null])` field reads back as `MissingRequiredField`. | In an RPC argument or reply, a queue message, a cell, a `Memo` value or an attachment, use `x ?: a` or `x : Try(a, [Missing])` for a field that can be empty. A list item, a tuple item, a `Dict` value and the root keep `Err(Null)`. No type of the platform has such a field. |
| `Memo` has no error type: the loader is an argument of `get!` | `Memo(a, e)`. `Memo.new(name, { max_age_ms, load! })`, then `memo.get!()`. On Roc nightly 2026-10-21 and later, a `Memo` constant that another module uses (or that two uses join with other `Infra(...)` errors) is a type mismatch at `?`, so the `Memo` had to be a function. | `Memo(a)`. `Memo.new(name, { max_age_ms })`, then `memo.get!(load!)`: `get! : Memo(a), (() => Try(a, e)) => Try(a, e)`. The error type comes from the loader at each call, so a `Memo` constant works in each module. The cache is the same: the pin of the name, `max_age_ms`, `clear!`. | Remove `load!` from `Memo.new`, give it to each `get!`, and write `Memo(a)` in place of `Memo(a, e)`. A `Memo` that was a function (`config = \|\| Memo.new(...)`) can be a constant again. Give the same loader at each call of one `Memo` (`MODULES.md` 9). |
| `Kv.get_with!` raises a `cache_ttl_ms` under 30 s to 30 s | A `cache_ttl_ms` under 30,000 was `Err(Infra(KvErr(..)))` (KV refuses a `cacheTtl` under 30 s). | The platform raises it to 30,000, so the read is `Ok`. The same for `get_with_metadata_with!` and the `Io` twins. This is the rule of `put_with!`, which raises a `ttl_ms` under 60 s to 60 s. | Nothing. Code that matched that `KvErr` can drop the match (`MODULES.md` 5.2). |
| WebSockets: errors of `send!` and `close!`, who closed, subprotocols, a bounded receive queue (`MODULES.md` 12) | `send!` gave `Closed` for each throw. `close!` gave `{}` and dropped a throw. `WebSocket.Closed` was `{ code, reason, clean }`. A client could not read the subprotocol of the server, and a server could not pick one. The receive queue of a socket had no limit. A `receive!` after `close!` could give `Closed` with 1006 "Network connection lost." for a clean close (an `error` event of workerd was the close record). | `send!` of `WebSocket` and `Object.Socket`: `Try({}, [Closed, Infra([SocketErr(Thrown)])])` (`Closed` for a closing or closed socket). `close!`: `Try({}, [BadCode, TooLarge])`. `Closed` has `by : [Peer, Us, Transport]`. New: `WebSocket.accept_with!` (`protocols`, `max_queued_bytes`), `protocol`, `protocols`, `pick_protocol`, `default_max_queued_bytes`, `closed!` (the close record with no message taken), `extensions` (the `Sec-WebSocket-Extensions` of a client, `NotReported` for a server); `connect_with!` takes `max_queued_bytes`; `Object.Self.accept_with!` takes `protocols`. A message that comes while the queue holds 4 MiB or more closes the socket with 1008. A clean close gives its own code (`MODULES.md` 12.2, "The `error` event"). | Write `_ = socket.close!(...)` (or handle the `Try`) where `close!` was a statement. A match on the error of `send!` adds the `Infra` arm. A record pattern on a `WebSocket.Closed` names `by` (or `..`). An app that reads slowly from a fast peer sets `max_queued_bytes`. |
| Roc nightly 2026-10-26 and later | The platform gave a warning (exit code 2). | `roc check` and `roc build` of the platform and the examples give 0 errors and 0 warnings. The nightlies 2026-10-19, 2026-10-26 and 2026-10-27 work too. `compat/last-stack-first-nightly` pins 2026-10-31 (f7bef6b), the nightly of the release build. From nightly 2026-10-28, the compiler adds 3 exports to each wasm module (`__stack_pointer`, `__stack_low`, `__stack_high`) and a maximum memory of 4 GiB minus the stack (65,520 pages). The platform does not use the 3 exports: the host owns the stack pointer. | A top-level `Io` value that another module joins with other `Infra(...)` errors is a type mismatch at `?` on 10-21 and later: write it as a function (`MODULES.md` 9). A `Memo` has no such problem in 0.0.2 (the row above). |

The platform header has roc-cbor 0.6.1: an app that adds the roc-cbor URL too uses the same URL (`examples/hello/with_cbor.roc`).

The module names do not change. `MODULES.md` 1, "Modules", now marks the low-level modules (`Cbor`, `Native`, `Io`, `Js`): an app needs only `Cbor`, `Native` and the `Io` functions `run!`, `both!`, `all!`, `race!`, `timeout`. `Io.new` and `Io.sync` (for a binding author) stay in `Io`: they cannot move to `Js` (Roc refuses the import cycle).

Needs: a Roc nightly (see "Supported nightlies"), Node (JSPI: the tests use Node 26) and `wrangler` (the tests use Wrangler 4). Install Wrangler on the machine (see the Cloudflare documentation). It is a program, not a file of a project.

### Supported nightlies

Supported nightlies: `nightly-2026-11-27-f79ae91` (the `min_nightly` of `js/cfw.json`) to `nightly-2026-12-18-7727458` (the build of 0.0.13, `compat/last-stack-first-nightly`). A later nightly is not checked before a release: the scheduled job `nightly-layout` builds and tests each new one, and it opens at most one issue in 7 days (`ISSUE_PERIOD_DAYS` in `.github/workflows/nightly-layout.yml`). The nightlies of 0.0.10 and older do not compile 0.0.11: use the release of the table above that has your nightly.

| Nightly | Result |
| --- | --- |
| 2026-12-18 (7727458) | The release build of 0.0.13. All tests pass. See "Changes in 0.0.13" |
| 2026-12-16 (0107675) | Pass with 0.0.13 (`research/min-nightly/try.sh`: conformance 530 passed, 0 warnings) |
| 2026-11-27 (f79ae91) | The release build of 0.0.11 and 0.0.12, and the `min_nightly`. Pass with 0.0.13 (conformance 530 passed, 0 warnings). See "Changes in 0.0.11" |
| 2026-11-07 to 2026-11-26 | Not supported. 11-07 to 11-09: the compiler panics on the conformance app. 11-10 to 11-24: not checked with the port (the job `nightly-layout` failed on the codec changes). 11-25 and 11-26: the job failed on `minimum_memory`. 11-26 with the port of 0.0.11: a `roc build --opt=speed` did not finish in 6 min (the `TraceItem` parser before its fix) |
| 2026-11-06 (34f137a) | The release build of 0.0.8 to 0.0.10. Not supported by 0.0.11 (roc-cbor 0.6.0 does not compile with it) |
| 2026-10-31 (f7bef6b) | The release build of 0.0.2 and 0.0.3. All tests passed then |
| 2026-10-27 (de79a0f), 2026-10-21 (5349569), 2026-10-19 (601b54c) | Pass. The wasm has no `__stack_pointer`, `__stack_low` and `__stack_high` exports (the compiler adds them from 2026-10-28). The platform does not use them, so only `bench/exports-test.mjs` sees the difference |
| 2026-10-18 (1df370f), 2026-10-14 (38a3029) | Not supported: the compiler crashes (SIGSEGV in `monotype`) on the conformance app. A small app can build, but a larger one can crash the compiler |
| 2026-10-09 and older | Not supported: the module is not stack-first, and the shim refuses it |

`sync` checks the nightly (`MODULES.md` 3, "`sync`, the Roc nightly"). The wasm file does not record the compiler version. A wasm with the stack exports is from 2026-10-28 or later, so it is new enough. For an older wasm, the `roc:` pin of the app header decides: a pin older than `min_nightly` is a warning (exit 0, and exit 1 with `--check`). With no pin, `sync` prints a note.

## Use it in this repository

The root `talon.toml` has the scripts of the examples. They need Talon (`tln`), the Roc nightly of `compat/last-stack-first-nightly` (`tln roc install <name>`), and Node.

| Command | What it does |
| --- | --- |
| `tln run hello` | `roc build` of `examples/hello/main.roc`, then `node js/cli.mjs sync` (it writes `examples/hello/worker.js` and checks `wrangler.toml`) |
| `tln run auction` | `roc build` of `web.roc` and `ledger.roc`, then `sync` of each Worker |
| `tln run examples` | Both |

The scripts run from the root: a build inside `examples/auction/` gives `PathOutsideWorkspace`. The `worker.js` files of the examples import `../../js/index.js`: the relative path from the entry file to `js/`, where `sync` runs from. `git diff --exit-code examples/` after `tln run examples` must be empty.

## Use it in your project

A project has three files: `main.roc`, `worker.js`, `wrangler.toml`. A fourth, `talon.toml`, holds the scripts and the pin of the helper `roc-cfw`. The shim is a copy of `js/` of the platform bundle in `.roc-cfw/` (gitignored). `roc-cfw sync` makes the copy and runs the command `sync` of the shim, which writes `worker.js`.

These steps were checked on 2026-10-27 with the versions in the table (platform 0.0.1). They were not run again for 0.0.10: `tln init` and `tln add` download releases, so a run needs the network and a published release. The commands and the files that they write did not change since then. The transcript below is from platform 0.0.1: since 0.0.2 the build gives 0 warnings.

| Program | Version that was checked (2026-10-27) | Note |
| --- | --- | --- |
| Talon (`tln`) | 0.0.1 | `install.sh` of the release |
| Platform | 0.0.1 | `tln init` selects the newest release |
| `roc-cfw` | 0.0.1 (`Karakatiza666/roc-cloudflare-workers-cli`) | Pinned in `talon.toml` `[tools]` of each project. No global install |
| Node | 26 (JSPI) | `sync` runs the app in Node to read its manifest |
| Wrangler | 4.151.0 | Installed on the machine, not a project file |

The steps, with the output of a real run (`research/talon-fit/trial-0.0.1/`):

```text
$ mkdir hello && cd hello
$ tln init --platform Karakatiza666/roc-cloudflare-workers
check: passed
build: passed
.../hello/main.roc
  + roc: nightly-2026-10-27-de79a0f
created main.roc                       # the platform URL, the roc: pin, a stub body
created .github/workflows/ci.yml

$ tln add --tool Karakatiza666/roc-cloudflare-workers-cli --as roc-cfw
building Karakatiza666/roc-cloudflare-workers-cli 0.0.1 with nightly-2026-10-14-38a3029
added tool roc-cfw 0.0.1 (Karakatiza666/roc-cloudflare-workers-cli)
.../hello/talon.toml: tools.roc-cfw = { ref = "Karakatiza666/roc-cloudflare-workers-cli@^0.0.1", url = "https://github.com/.../0.0.1/9fJGynVVjWajYb1sgwTGs7bFLRxB75VHuxMxnGu75UU8.tar.zst" }

$ tln x roc-cfw -- init
roc-cfw: wrote main.roc, ./wrangler.toml (name hello), ./talon.toml, ./.gitignore
roc-cfw: next: tln run build

$ tln run build                        # platform 0.0.1: 1 warning, so exit 2 and Talon 0.0.1 stops (0.0.2 and later: 0 warnings)
0 errors and 1 warning found in 5.7s while successfully building:
    app.wasm

$ tln x roc-cfw -- sync                # the second step of build
roc-cfw: copied .../roc/packages/GcDNxAwPR5tSzqU8T2Kdj35CK3sQMRQDB8ywwfZKdrm/js to .roc-cfw
worker.js: written (0 object classes, 0 entry points)
wrangler.toml:
  ok      main = "worker.js"
  ok      compatibility_date = "2026-10-01"
  ok      compatibility_flags has enable_request_signal
  ok      compatibility_flags has global_fetch_strictly_public
  ok      [[d1_databases]] DB (d1)

$ wrangler dev --local                 # tln run dev runs build first, so it stops as build does
$ curl http://127.0.0.1:8787/
hello from Roc
```

| Step | Writes |
| --- | --- |
| `tln init --platform ...` | `main.roc`: the platform URL, the pin `roc: "<nightly>"` (the newest nightly that passes the check and the build), the body `event! = \|_\| crash "write the app"`. Also `.github/workflows/ci.yml` |
| `tln add --tool ... --as roc-cfw` | `talon.toml` `[tools] roc-cfw`: the range (`ref`) and the locked release URL (`url`). Talon builds the tool with its own nightly. `--as roc-cfw` sets the key that the template scripts use (the default key is the repository name) |
| `tln x roc-cfw -- init` | The template of the platform (`js/template/` of the bundle): the app body in `main.roc` (the header stays), `wrangler.toml` with the directory name, `[scripts]` in `talon.toml` (`[tools]` stays), `.gitignore` (`app.wasm`, `.roc-cfw/`, `.wrangler/`) |
| `tln run build` | `roc build --target=wasm32 --no-cache --output=app.wasm main.roc`, then `roc-cfw sync`: `.roc-cfw/`, `worker.js` |

The scripts that `init` writes:

| Script | Steps |
| --- | --- |
| `build` | `roc build ... main.roc`, `roc-cfw sync` |
| `check` | `roc build ... main.roc`, `roc-cfw sync --check` (for CI: writes nothing) |
| `dev` | `@build`, `wrangler dev --local` |
| `deploy` | `@check`, `wrangler deploy` (first `wrangler d1 create <name>` and the id in `wrangler.toml`) |

The commands of `roc-cfw` (run them with `tln x roc-cfw -- <command>`, or as a step of `[scripts]`, where the key `roc-cfw` is the project pin):

| Command | What it does |
| --- | --- |
| `roc-cfw shim [--file main.roc]` | Finds `js/` of the platform of the app (`tln path pf`), checks `js/cfw.json` (`api` 1), and copies `js/` to `.roc-cfw/` when the platform hash changed (stamp `.roc-cfw/.platform`). Runs no node |
| `roc-cfw sync [--file main.roc] [sync args]` | `shim`, then `node .roc-cfw/cli.mjs sync --file <app> [sync args]` (the table below). The exit code is the exit code of `sync` |
| `roc-cfw init [--name <name>]` | Writes the template (the table above). It replaces only a stub body and never writes over a `wrangler.toml` |
| `roc-cfw help` | The usage |

Update of the platform: `tln update pf` (a new URL in `main.roc`), then `tln run build`. `roc-cfw sync` sees a new hash and copies the new `js/`. The shim and the host must come from the same release. `tln update roc-cfw` moves the helper inside its range.

The manual way, with no helper (a fallback):

```sh
# main.roc with the release URL (tln init --platform ...), wrangler.toml and .gitignore from js/template/ of the bundle
cp -r "$(tln path pf)/js" .roc-cfw    # tln path pf: the directory of the platform in the package cache
roc build --target=wasm32 --no-cache --output=app.wasm main.roc
node .roc-cfw/cli.mjs sync           # writes worker.js, checks wrangler.toml
wrangler dev --local
```

For an update, copy `js/` of the new bundle to `.roc-cfw/` again and run `sync`. Here `roc` is the proxy that `tln setup` installs.

The command `sync` of the shim (`roc-cfw sync` runs it):

| Command | What it does |
| --- | --- |
| `node .roc-cfw/cli.mjs sync` | Reads the manifest of `app.wasm`, writes `worker.js` (one export line for each class, then `makeHandler`), and checks `wrangler.toml`: `main`, the compatibility date and flags, `durable_objects.bindings`, `migrations` (`new_sqlite_classes`), the bindings of `Worker.new({ bindings })`, `triggers.crons` of `Worker.new({ crons })`. It also checks the link to the other Workers of the same repo: a service binding or a `namespace_remote` goes to a Worker by its name in the Wrangler config, so `sync` finds that Worker (its config and its built wasm) and compares the interface names (`Rpc.iface("Ledger")`). It also checks the Roc nightly of the app against `min_nightly` of `cfw.json` ("Supported nightlies"). It prints the parts to add and gives exit 1 when one is missing or wrong. `--check`: write nothing (for CI). |

The steps below say what each file has.

1. The app (`examples/hello/main.roc`). The header has the platform and nothing else. Put the release URL in place of `X.Y.Z/<hash>` (the URL of the latest release, in "What a release has"). The platform brings `Http`, `Cbor` and the types of `roc-lang/http`: the app has no `http` and no `cbor` entry.

```roc
app [event!] { pf: platform "https://github.com/Karakatiza666/roc-cloudflare-workers/releases/download/X.Y.Z/<hash>.tar.zst" }

import pf.Worker
import pf.Request
import pf.Response

fetch! : Request => Try(Response, _)
fetch! = |_req| Ok(Response.from_text(200, "hello from Roc"))

worker = Worker.new({ fetch!: fetch! })

event! = |e| worker.event!(e)
```

| What the app writes | Meaning |
| --- | --- |
| `app [event!]` | The one function that takes every event (`API.md` 10.1). |
| `Worker.new({ fetch!, scheduled!, queue!, ... })` | A record with the handlers that the app has, each with its own error type. One field: `Worker.new({ fetch!: fetch! })` (`{ fetch! }` alone is a block). `worker.event!` sends each event to its handler. A kind with no handler is `Unhandled`. |
| `import pf.D1`, `pf.R2`, `pf.Kv`, ... | The modules of `MODULES.md`. A binding is `D1.binding("DB")`: the name is the name in the Wrangler config. A Durable Object namespace takes its class value: `Object.namespace("ROOMS", { class: room })`, with `room = Object.class("Room", ...)`. The namespace has the interface of the class, so `call!` takes the `Rpc` constants of that interface only (`Rpc(Room, ..)`, with `Room := []`). `Worker.new` takes `objects: [room.erase()]`. For a class of this Worker with no importable value (a module cycle): `Object.namespace_named("ROOMS", "Room", room_iface)`. For a class of another Worker: `Object.namespace_remote("FAR", { class: "Room", script: "other" }, room_iface)`. `room_iface : Rpc.Iface(Room)` is `Rpc.Iface.{}`. |
| `Worker.new({ ..., bindings: [db.declare(), rooms.declare()] })` | The bindings that the app uses, in the manifest (`MODULES.md` 3). The shim checks at the first event that `env` has each one with its kind, and `sync` checks the Wrangler config. Optional. |
| `Worker.new({ ..., crons: [Worker.cron("*/5 * * * *", settle!)] })` | A handler for each cron expression, in place of one `scheduled!` that matches `s.cron()`. `sync` checks `triggers.crons`. `scheduled!` stays: it gets the runs of the other crons. |
| `req.method()`, `req.url()`, `res.status()` | `Request`, `Response` and the payloads of the handlers are opaque: the app reads them with methods, and a field read does not compile (`MODULES.md` MC15). A function with no argument is `f!()` (MC14). |
| `import pf.Cbor` | Typed data as CBOR. It wraps roc-cbor, so no `cbor` entry. An app may add the same roc-cbor URL: the types are the same. |

2. Build the app. Use `--no-cache`, so that each build of the same source gives the same bytes: a build with a warm build cache gives other bytes than a clean build (`research/no-cache-repro/README.md`). No wrong behavior of a warm build is known (the conformance run passes on both), but a release and a test must build what a clean machine builds.

```sh
roc build --target=wasm32 --no-cache --output=app.wasm main.roc
```

Use the default build mode (`--opt=speed`) or `--opt=size` for a release. `--opt=dev` also works for the platform: with roc-cbor 0.6.1 its own typed reads (D1 rows, a BLOB, `Memo` values, RPC and queue data) are right in a dev build. Your own code is not safe in a dev build when it calls `I128.to_u8_try`, `I128.to_u16_try`, `I128.to_i8_try` or `I128.to_i16_try`: on nightly 2026-10-31 the wasm32 dev backend gives a wrong result for them, until [roc-lang/roc#12782](https://github.com/roc-lang/roc/issues/12782) is fixed. Convert through `I64`, or build with `speed`.

**Stack size.** The platform header has `initial_stack_size: 1048576` (1 MiB). A speed or size build uses it. A `--opt=dev` build needs more: its frames are large ([roc-lang/roc#12922](https://github.com/roc-lang/roc/issues/12922)), and the derived CBOR codec of a value nested 50 levels deep overflows 1 MiB (the request traps with "memory access out of bounds"). The header cannot depend on `--opt`, so add `--wasm-stack-size=2097152` (2 MiB) to a dev build: `roc build --opt=dev --target=wasm32 --wasm-stack-size=2097152 --output=app.wasm main.roc`. The flag replaces the header value, and the host reads the stack from the linker, so nothing else changes. A dev build without the flag keeps 1 MiB. `bench/stack-modes.sh` checks all of this (stack sizes of speed, size and dev builds, a value nested 50 levels deep in dev, and a control that fails at 1 MiB). The size for dev builds of the Talon scripts of the repository is in `compat/dev-stack-size`.

A `roc build` with warnings and no errors exits with 2, and it still writes the `.wasm` file. In a Talon script (Talon after 0.0.1), accept it on the build step: `{ run = "roc build --target=wasm32 --no-cache --output=app.wasm main.roc", ok-exit = [2] }` (Talon R-RUN18). Talon 0.0.1 has no `ok-exit` (it refuses a step table with that key): there, the step stops the script, and you run the next steps by hand (`tln x roc-cfw -- sync`, then `wrangler dev --local`). The template `talon.toml` keeps plain steps for this reason.

A `roc build` with type errors still writes the `.wasm` file. It prints "N errors and 0 warnings found ... while successfully building" and exits with 1 (checked 2026-10-20 with one bad line). A build is good only when the exit code is 0 and the text is "0 errors and 0 warnings". A script must check the exit code. In the repo, run the command from the root (a build inside `examples/auction/` gives `PathOutsideWorkspace`).

3. The shim. It is `js/` of the platform bundle, copied to `.roc-cfw/` (see above). The entry of the Worker is the file that `sync` writes. The import is the relative path from the entry file to the directory of `cli.mjs` (`./.roc-cfw/index.js` in a project, `../../js/index.js` in `examples/hello/worker.js`):

```js
// Made by roc-cloudflare-workers sync from the manifest of the app. Run it again after a change of the classes in Roc.
import app from './app.wasm';
import { makeHandler } from './.roc-cfw/index.js';

export default makeHandler(app);
```

`makeHandler(module, opts)` throws at load for a bad option, a module that is not stack-first, and a class with no export line. A binding of `Worker.new({ bindings })` that is not in `env` with its kind fails the first event. The options are in `js/options.js`. A Durable Object class or a named entry point of the app is one export line before the default export (`objectClass("Room")`, `entrypointClass("Admin")`, `API.md` AQ10): `sync` writes these lines. An app with options (`ops` and others) puts them in `worker.options.js` next to `worker.js`: its default export is the options object. `sync` then writes `import options from './worker.options.js';` and `makeHandler(app, options)`, and `sync --check` checks the import. `sync` never writes the options file (`MODULES.md` 3, "The options file"). `sync` also reads the app source (`--file`, default `<wasm name>.roc`, else `main.roc`) and warns of a handler that the app defines and `Worker.new` does not list (`sync --check` fails for it; `MODULES.md` 3).

4. The Wrangler config (`examples/hello/wrangler.toml`):

| Setting | Value | Why |
| --- | --- | --- |
| `main` | The `worker.js` of step 3 | Wrangler compiles the `app.wasm` import itself. |
| `compatibility_date` | `2026-10-01` or newer | The date of the tests (`conformance/run.mjs`). |
| `compatibility_flags` | `["enable_request_signal"]` | Without it `request.signal` never fires: a task does not stop when the client goes away (`API.md` 10.2). |
| `compatibility_flags` (the same list) | `"global_fetch_strictly_public"` too | Without it a `fetch` of another Worker of your account on workers.dev gives 404 `error code: 1042` on the edge (local runs do not show it). With it, `fetch` goes to the public internet. For a Worker of your account, a service binding is the other way. |
| Bindings | Names that the app uses in `X.binding("NAME")` | One binding for each name. `sync` prints the part of each binding of `Worker.new({ bindings })` that is not in the config. |
| Durable Object classes | `new_sqlite_classes` in the migration, and `durable_objects.bindings` with the `class_name` of `Object.namespace` | The platform needs SQLite-backed classes (`MODULES.md` 7). `sync` checks both. |
| `triggers.crons` | The expressions of `Worker.cron` | `sync` checks them. A cron of the config with no `Worker.cron` needs a `scheduled!`. |
| `services` and `durable_objects.bindings` with `script_name` | The Worker of the link: its `name` in its own Wrangler config, in the same repo | The types check one Worker. `sync` checks the link: the other Worker must be built (its `.wasm` file, the one that its `main` imports, or `app.wasm`), and its entry point or class must have the same interface name as the binding. A Worker that `sync` does not find or that is not built is a note (build it with `roc build`), not a failure. |

5. Run and deploy:

```sh
wrangler dev --local
wrangler deploy
```

## Limits and known behavior

| Item | Value or behavior | Where |
| --- | --- | --- |
| Work after the response (`Response.after`) | 30 s after the response body is complete (the shim option `afterRespondMs`, the `waitUntil` limit of Workers). `Ctx` has no such function: use `res.after(work!)` | `MODULES.md` 11, `API.md` 10.2 |
| Window of a `Native.ZstdStream` | 8 MiB, a hard limit. A larger window is `WindowTooLarge`. `zstd_decode!` has no window limit | `MODULES.md` 1 ("`Native` in short"), `API.md` 8 |
| tar | Not in `Native`. Use roc-tar 0.0.2 (`https://github.com/Karakatiza666/roc-tar/releases/download/0.0.2/ynGk61syE32Lobjgwd3ZNRURf78xPGxr8Nzi1bSuhUr.tar.zst`), a streaming ustar, pax and GNU reader in pure Roc that takes the output of `Native.ZstdStream` | `MODULES.md` 1 |
| An HTTP method that workerd does not know (`BREW`) | `501 ERROR: Unrecognized request method.` from workerd. The Worker does not run | `API.md` 10.1 |
| A D1 bookmark in local D1 | Local D1 takes any bookmark text in `with_session!(After(b))`. A local test cannot check a bookmark | `MODULES.md` 5.1 |
| `.wrangler/` directories | `wrangler dev`, `wrangler d1 execute --local` and `getPlatformProxy` write local state in `.wrangler/` next to the Wrangler config, also when you run them from another directory (for example a test harness in `tests/` that names `../wrangler.toml`). A harness in a directory with its own config makes its own `.wrangler/` there. The template `.gitignore` has the line `.wrangler/`, which matches a `.wrangler/` directory at each depth. Delete these directories for a clean test: they hold the local D1, KV and R2 data | |

## Known gaps

Workers features that the platform does not have, and features that were not tested on the edge. A `Js` program can reach most of the missing APIs.

| Feature | State | Effect on an app |
| --- | --- | --- |
| A Workflow written in Roc (`WorkflowEntrypoint`, `step.do`) | Not possible: it needs calls from JS into Roc | `Workflows` is a client only |
| Workflows `restart`, `createBatch`, instance `delete` and `subscribe`; `create_with!` options other than `id` | Not built | Use a `Js` program |
| `HTMLRewriter` | Not possible: it needs calls from JS into Roc | No streaming HTML rewrite |
| `blockConcurrencyWhile` in a handler, `transactionSync` | Not possible: they need calls from JS into Roc. Only `init!` of a class runs in `blockConcurrencyWhile` | No explicit Durable Object transaction |
| KV-backed Durable Object classes | Refused (`MODULES.md` 7) | Use SQLite-backed classes |
| Images, Browser Rendering, mTLS, dispatch namespaces | No module | Use a `Js` program |
| Containers, Pipelines | No module, not checked | Not supported |
| `Ai`: binary output, `returnRawResponse`, an SSE parser for `stream!` | Not built | Use a `Js` program for image models |
| `Ai` and `Vectorize` result shapes | Tested with stubs only | Real results can differ |
| `TraceItem` fields `entrypoint`, `scriptVersion`, `cpuTime`, `wallTime`, `dispatchNamespace`, `truncated` | Not typed | A Tail Worker cannot read them |
| `Response.from_http`, `to_http!` | Not built | Convert by hand |
| Hyperdrive with a SQL driver | Only raw `Tcp` and `Hyperdrive.config!` | The app speaks the database protocol |
| A queue body that CBOR cannot write | The message is retried with an empty body until the retry limit or the dead letter queue. The handler does not see it | Send only values that CBOR can write |
| Not tested on the edge | `Tcp` StartTls, Ed25519, X25519, P-521, `location_hint`, `Email` `can_be_forwarded`, `web_socket_error!`, the socket limits, `binaryType` | Only local results (Miniflare, workerd) |

## Testing an app

The release has a test helper: `.roc-cfw/test.mjs` (Node) and `.roc-cfw/test-entry.js` (the part in the isolate). `roc-cfw shim` copies both with the rest of `js/`. It runs the built app (`app.wasm` and the shim) in Miniflare with local bindings, with no `.wrangler/` dir and no network. The design and the rules TH1 to TH21 are in `research/design-notes/test-helper.md`.

```js
// tests/app.test.mjs (node --test, or a plain script). The project has app.wasm and .roc-cfw/ (roc-cfw sync).
import { startApp } from '../.roc-cfw/test.mjs';

const app = await startApp({
  dir: '.',                                       // app.wasm, .roc-cfw/, worker.options.js, wrangler.toml
  now: 1767225600000,                             // the shim clock (Time.now_ms!, Memo, deadlines); null: the real clock
  d1: { DB: ['sql/0001_init.sql', 'tests/seed.sql'] },   // .sql files or SQL texts, run in order
  kv: { CACHE: { key: 'value' } },
  r2: { BUCKET: { 'a/b.txt': 'text' } },
  outbound: { 'GET https://api.github.com/repos/o/r': [{ status: 200, body: '{}' }, { status: 304 }] },
  count: ['DB'],                                  // count the calls of these bindings
});
const res = await app.fetch('/v1/x', { method: 'POST', body: '{"a":1}', headers: { 'content-type': 'application/json' } });
res.status; await res.text(); res.calls.DB.n;     // the D1 calls of this request
await app.reset();                                 // D1, KV, R2, the Cache API, the clock, the Memo pins: back to the start
await app.close();
```

| Call | Gives |
| --- | --- |
| `startApp(opts)` | The app in Miniflare. Options: `dir`, `wasm` (any path), `shim` (default `.roc-cfw` of `dir`), `config`, `now`, `d1`, `kv`, `r2`, `queues` (consumer settings), `outbound` (a table or a Node function), `services` (Node functions for service bindings), `bindings` (vars and secrets, on top of `vars` of the config), `compatibility` (`{ date, flags }`, default: the config), `count`, `hooks` (a module in the isolate), `options` (JSON `makeHandler` options on top of `worker.options.js`), `miniflare` (a dir or the module), `persist`, `modules`, `cf`, `miniflareOptions` (V4 options on top; a `ratelimits` key adds to the rate limits of the helper, any other key replaces the key of the helper), `ratelimits` (`{ NAME: { limit, period } }`, see Bindings) |
| `app.fetch(pathOrUrl, init)` | A `Response` with `calls` (`{ DB: { n, ops, list: [{ op, session, kind, name }] } }`, the calls of the tasks of this request only; a queue `send` item also has `body` and `contentType`, a `sendBatch` item `bodies`: see Count) and `sessions` (`{ DB: [withSession arguments] }`). `init.now`: the clock before the request. `res.request`: the number of the request (1, 2, ...) |
| `app.setNow(ms \| null)`, `app.advance(ms)`, `app.now` | The shim clock, through a control path (no Roc task, so no sweep). `app.now` is a getter: the clock of the isolate (`Time.now_ms!`), or `null` when the clock is real time (`Date.now`) |
| `app.scheduled({ cron, time, now })` | `{ outcome, noRetry }` of `/cdn-cgi/local/scheduled` |
| `app.queue(name, messages, { now })` | `name` is the queue name (the `queue` of `[[queues.consumers]]`), not the binding name. The result of the `queue` handler: `{ outcome, ackAll, retryBatch, explicitAcks, retryMessages }`. `retryBatch` is `{ retry, delaySeconds? }`, `explicitAcks` the acked ids, and `retryMessages` `[{ msgId, delaySeconds? }]`: `delaySeconds` is there when the consumer gives a delay (`retry_with!`, `retry_all_with!`; probe `research/test-helper/probes/p-retry-delay.mjs`). A message with no `timestamp` gets the helper clock |
| `app.d1(name)`, `app.kv(name)`, `app.r2(name)`, `app.queueProducer(name)`, `app.object(name)` | The Miniflare handles |
| `app.sql(name, texts)` | SQL between requests, split as the seeds (one statement at a time; a trigger body stays whole) |
| `await app.calls({ reset })` | Each counted call of any task since the last reset (`Response.after` work, objects, alarms) |
| `app.idle(ms = 5000)` | Waits until the shim has no task (a throw with the count after `ms`) |
| `app.outbound()` | `{ log: ['GET https://...'], count: { 'GET https://...': 2 }, unmatched: [...] }` |
| `app.reset()` | Waits for `idle`, then: D1 (drop the user tables and views, run the `d1` seeds again), KV and R2 (delete each key, seed again), the Cache API keys that the app put (`caches.default` and `caches.open(name)`), the clock (the `now` of the start), the pin table (`Memo`, `Js.pin!`), the calls, the outbound log and the answer order, `app.logs`. The isolate and the wasm stay. The rate limit counters (the key of each `limit` call gets a prefix with the number of resets: Miniflare keeps the counters in a Durable Object that Node cannot clear, so the old counters stay but are not used again). Not reset: Durable Object storage and alarms, queue messages in flight, module globals of JS (`ops`, `hooks`) |
| `app.logs` | The structured log lines of workerd |
| `app.close()` | Disposes Miniflare and removes the run dir |
| `app.takeTrace()` | With `CFW_TEST_TRACE=<file>` (an app on the trace host, `research/alloc/README.md` 6): the trace records since the last take. Allocator research only |
| `app.mf`, `app.url`, `app.manifest`, `app.token` | The Miniflare instance, its URL, the manifest of the wasm, and the token of the control path (no promise of stability) |
| `TEST_API` (export) | `1`, equal to `test` of `cfw.json`. A breaking change of `startApp` adds 1 |

| Rule | What the helper does |
| --- | --- |
| Bindings | It reads the manifest of the wasm in Node. Each declared D1, KV, R2, queue producer, rate limit and object class of this Worker is made, seeded or empty (an object class is SQLite-backed). A rate limit binding (`RateLimit.binding`) gets `{ limit, period }` from the option `ratelimits`, else from `[[ratelimits]]` or `unsafe.bindings` of type `ratelimit` in the config (`simple`, `namespace_id`), else `RATELIMIT_DEFAULT` (export of `test.mjs`): 100 in 60 s. Miniflare allows `period` 10 or 60 only (else a throw). Miniflare counts by the real wall clock, not by `app.setNow`. A seed of a binding that the app does not declare is a throw with its name. A kind with no local form (`ai`, `vectorize`, a service) needs `services`, `bindings` or `hooks`. Queue consumers: the `queues.consumers` of the config. A config with no `queues.consumers` and an app with a `queue` handler: the Worker consumes each of its producer queues, so its own sends go to its `queue` handler. To keep the sends in the queue (a test that checks only `calls`), put `consumers = []` in `[queues]` of the test config. A D1 seed text runs as one batch; when the batch fails, its statements run again one at a time, so the error names the bad statement |
| Seeds | Each seed text is one D1 batch (all or nothing). When the batch fails, the statements run again one at a time, so the error names the statement that fails. The statements before it stay in the database: after a failed seed, the database is partly seeded. Fix the seed, then `app.reset()` or a new `startApp` |
| Count | `count: [names]`. A call is one round trip: D1 `all`, `run`, `first`, `raw`, `batch`, `exec` (`prepare`, `bind`, `withSession` are not calls); KV `get`, `getWithMetadata`, `put`, `delete`, `list`; R2 `get`, `head`, `put`, `delete`, `list`, `createMultipartUpload`, `resumeMultipartUpload`; a queue `send`, `sendBatch`; a rate limit `limit`. A queue `send` item in `list` also has `contentType` and `body`: `{ bytes (base64), size, value?, truncated? }`. `bytes` is the CBOR of the message (the UTF-8 for a text, the raw bytes for the type `bytes`), `value` the decoded value (a `BigInt` is `{ $bigint }`, a byte string is `{ $bytes }`). A `sendBatch` item has `bodies`, one such object (with `contentType`) for each message, and counts as one call. `delaySeconds` is kept when the call gives it: on a `send` item, on each message of `bodies`, and on a `sendBatch` item for the batch options (0.0.5). `bytes` keeps 4096 bytes at most (`BODY_MAX` of `test-entry.js`; `size` is the full length): a longer body has `truncated: true` and no `value`, because the calls of a request travel in a response header. The count uses the shim option `wrapEnv` (`MODULES.md` 3) |
| Hooks | `hooks: 'tests/hooks.js'`: a module in the isolate. Its exports `wrapEnv(env, info)` and `fetch(request, env, next)` run after the count. Its local imports are in the module list |
| Outbound | A table `{ 'METHOD url': [answer, ...] }`: each request to a key takes the next answer, then the last again. An answer is a `Response`, or `{ status, headers, body, chunked }`. The helper sets `Content-Length` from the body. `chunked: true` sends the body in chunks with no length: use it for a byte count or a size limit test (workerd frames a body by its `Content-Length`: a smaller value cuts the body, a larger one makes the read wait). A request with no key gets a 599 and goes to `unmatched`. A Node function in place of the table, or of one answer, gives a `Response` or an answer object |
| Run dir | `<tmp>/cfw-test-<pid>-<n>` for each app, and `TMPDIR` is `<tmp>/cfw-test-<pid>` (the `miniflare-*` dirs) while an app runs. `close`, exit, SIGINT and SIGTERM remove them |
| Miniflare | The option `miniflare`, env `MINIFLARE`, `miniflare` or `wrangler/node_modules/miniflare` from the project, the global wrangler of this node. Else a throw with each place. Tested with wrangler 4.151.0 (Miniflare 5.20261012.0-beta, `convertV4MiniflareOptions`) |
| Options file | `worker.options.js` and its relative imports are in the module list. An import that is not relative (an npm package) is a throw: give it in `modules`, or bundle the file |

The traps of a test setup. The helper avoids T1 to T3, T5, T6 and T8 by default.

| Trap | Effect | The helper |
| --- | --- | --- |
| T1 | `dispatchFetch` with a string body adds `Content-Type: text/plain;charset=UTF-8` | Sends a text body as UTF-8 bytes |
| T2 | Node `fetch` (undici) adds `Cache-Control: no-cache` and `Pragma: no-cache` to a request with `If-None-Match` | `cache: 'force-cache'` when the test gives no `cache` |
| T3 | `wrangler d1 execute --local` and `getPlatformProxy` make `.wrangler/` dirs next to the config | Uses neither: the state is in memory (or under the run dir with `persist`) |
| T4 | Local D1 accepts any bookmark (`withSession("bookmark-abc")` gives no error) | No fix: `res.sessions` records the argument |
| T5 | Miniflare leaves `miniflare-*` temp dirs after a kill | Its own `TMPDIR`, removed on exit and on a signal |
| T6 | With no `cf` option, Miniflare fetches `request.cf` from the network at start | A fixed `cf` (option `cf`) |
| T7 | A clock that jumps forward makes the next sweep cancel the tasks in flight past their deadline, also `Response.after` work | No fix: move the clock when `app.idle()` is done. `Date.now()` of JS, the Cache API `max-age` and alarm times stay on the real clock |
| T8 | `redirect: 'follow'` of `dispatchFetch` hides a 3xx of the app | `redirect: 'manual'` |
| O1 | The helper marks each request with the header `cfw-test-request` | The isolate part removes it before the app runs (the copy keeps `request.signal`) |

## Build from source

```sh
ZIG=<zig 0.17> bench/build.sh      # the hosts, the glue, the test apps
ZIG=<zig 0.17> WORKERD=<workerd> bench/test-all.sh
ZIG=<zig 0.17> scripts/bundle.sh 0.1.0-rc.1   # dist/: the bundle
scripts/test_bundle.sh                        # the examples against dist/, in wrangler
```

## Make a release

The steps, and what the first release needs, are in `PLAN.md` ("Status of steps 11a, 11b"). The release notes template is `.github/release-notes.md`.

## License

UPL-1.0, see `LICENSE`.
