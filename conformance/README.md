# Conformance app

The app of `PLAN.md` 8c: one route for each function of a phase A module and for its `Io` twin, run in Miniflare (used as a library, with local bindings). The app is on the bench platform (`bench/platform/main.roc`), so the worker can read the waits of each task (the bench export `task_waits`) and the task table.

```mermaid
flowchart LR
    R["run.mjs"] -->|"checks/*.mjs: options (bindings)"| M["Miniflare: worker.js, js/*.js, app.wasm"]
    R -->|"dispatchFetch /module/function"| M
    M --> A["app.roc: one line for each module"]
    A --> F["&lt;Module&gt;Routes.roc: route!"]
    M -->|"x-waits, x-ms, the log lines of workerd"| R
```

| File | What |
| --- | --- |
| `app.roc` | The dispatcher: `/<module>/...` goes to `<Module>Routes.route!` (one `import` line and one `match` line for each module). Its header has no `cbor` entry: `D1Routes.roc` and `CborRoutes.roc` use `import pf.Cbor` (the platform module that wraps `roc-cbor`). |
| `<Module>Routes.roc` | The routes of one module: `route! : Request, List(Str) => Response`. Each route gives a text that the check compares. |
| `Q.roc` | Query parameters: `Q.text(req, name)`, `Q.num(req, name)` |
| `QueryRoutes.roc`, `checks/query.mjs` | `Request.query`, `query_all`, `query_pairs` against `new URL(url).searchParams` of Node: `GET /query/parse?<query>` (the URL as Miniflare gives it) and `POST /query/of` (the body is a URL: a fragment, a tab). |
| `BodyRoutes.roc`, `checks/body.mjs` | `Body.chunk!` and `chunk_with!`: the fill to 64 KiB of a fast stream, `fill_bytes` and `max_bytes`, a slow stream (each part when it comes), the end, and `bytes!` after a chunk (the read that a fill left) |
| `worker.js` | `makeHandler` of the app, the option `ops`, and the headers `x-waits` (waits of the task), `x-awaits` and `x-calls` (the crossings: calls of `js_await` and `js_call`, from `stats.crossings` of the runner) and `x-ms` on each response. `GET /__stats`: the task table. The shim option `now` is `Date.now()` plus a skew: `GET /__clock?skew=<ms>` sets it (`checks/clock.mjs`). |
| `run.mjs` | Starts a local HTTP server and Miniflare, runs each check of `checks/*.mjs` (in name order), then the check `end` (no task, ref, context, alarm or live byte). One line for each check: `PASS <name>` or `FAIL <name>: <why>`. Exit 1 on a failure. Its TMPDIR is `.cache/tmp/run-<pid>` (the temp dirs of Miniflare), removed at the end, also after `FAIL start`, a throw and SIGTERM. |
| `checks/<module>.mjs` | `options`: the Miniflare options of the module (its bindings). `checks`: a list of `[name, async (t) => detail]`. |
| `bindings.js` | The JS stubs for the bindings that Miniflare has no local form of (Workers AI, Vectorize) or whose data a test must see (Analytics Engine, version metadata, a workflow binding): plain objects that record each call. `withStubs(env)` puts them in the env of each request (`worker.js`). `GET /__stub_calls`: the record. `POST /__stub_reset`: clear it. It also has the two workflow classes (`Flow`, `Waiter`) of the local Workflows binding. |
| `checks/clock.mjs` | The one clock of the shim (option `now`) in its own Miniflare (`taskDeadlineMs` 3 s): `Time.now_ms!`, `Memo` `max_age_ms`, `Io.timeout_at`, a deadline sweep and `set_alarm_in!` follow a skew of the clock. Timers stay real. |
| `checks/trap.mjs` | `on_trap` (`MODULES.md` 3, `API.md` 10.3) in its own Miniflare with `bench/out/app_trap.wasm` (env `TRAP_WASM`) and its own entry: crash twice (a new body each time), `Err`, the `fetch` of the object class `Box` and of the entry point `Ep`, a crash after `Response.after` |
| `canon.mjs`, `assets/` | `canon(value)`: JSON text with the keys in order (Roc writes the fields of a record in name order). `assets/`: the files of the local `Assets` binding. |
| `assert.mjs` | `eq`, `ok`, `answer(r, text)` (a 200 with that body) |
| `reverts.mjs` | The revert checks: a real edit, a build, a run, a restore (`PLAN.md` 8c, "Status of step 8c, wave 1") |
| `AfterRoutes.roc`, `checks/after.mjs` | `Response.after` in a Worker `fetch!` and in the named entry point `After` (8h wave B): early response, order, failing work. R2 multipart of a stream with no length uses the bucket `TRACE` (`bindings.js` records its multipart calls). |
| `must-not-compile.sh`, `must-not-compile/` | A `Secret` in `Log` fields and in a CBOR encode (`pf.Cbor`) does not compile; the controls with `s.reveal()` do. Also `Cache.put!` as a statement, `Ctx.wait_until!` of `cache.put`, `.after` in a cron handler (8h wave B) |
| `edge-forms-test.mjs` | The checks that have a local form and an edge form of an answer (`t.edge`): each passes with the answers of the edge when `t.edge` is true and fails with them when it is not (`PLAN.md` 11c, EP7). No Miniflare. |
| `tmpdir-test.sh` | `run.mjs` leaves no temp dir: a normal run, a `FAIL start` run and a run killed with SIGTERM |

Run:

| Command | Does |
| --- | --- |
| `bench/build.sh` | Builds `bench/out/conformance.wasm` with the other apps |
| `node conformance/run.mjs [wasm] [filter]` | All checks, or the checks whose name has the filter. Env `MINIFLARE`: the miniflare package (default: the one of the global wrangler of this node). |
| `ROC=... node conformance/reverts.mjs [filter]` | The revert checks. The filter is a text of a name, or texts joined by a vertical bar. At its start it removes the `.cache/tmp/run-<pid>` dirs of runs that are not alive. |
| `ROC=... conformance/must-not-compile.sh` | The must-not-compile checks |
| `conformance/tmpdir-test.sh [wasm]` | The temp dir check of `run.mjs` |
| `node conformance/edge-forms-test.mjs` | The edge forms of the checks, with the answers of the edge (no Miniflare) |

What a check gets (`t`):

| Field | What |
| --- | --- |
| `t.get(path, init)` | `{ status, body, waits, awaits, calls, ms }` of `dispatchFetch`. `awaits` and `calls` count the crossings of the request ("one crossing" tests). |
| `t.server` | The URL of the local server: `/hello`, `/ten`, `/slow` (2 s), `/echo` (method, header `x-test`, body), `/status/<n>`, `/big?n=` and `/drip?parts=&size=&gap=` (byte i is i % 251, `checks/body.mjs`), `/json?n=` (a JSON list of texts of about n bytes, `checks/http.mjs`) |
| `t.edge` | `undefined` here, `true` in `edge/run-edge.mjs`. A check with a local form and an edge form of an answer reads it (assets media type, workflow id, rate limit, jurisdiction, queue batch text, `Http` errors of 8d, R2 multipart `Meta`, the headers that Cloudflare adds, the `cf` of the client, KV that is eventually consistent: `PLAN.md` 11c, EP7). The local form stays strict. |
| `t.wsEcho` | `undefined` here. In `edge/run-edge.mjs`: the WebSocket echo server of the echo Worker (`checks/websocket.mjs` uses it in place of its local server, which the edge cannot reach) |
| `t.logs` | The structured log lines of workerd (`{ level, message }`) since the start |
| `t.mf` | The Miniflare instance (`getD1Database`, `getR2Bucket`, ... to set up or read data) |
| `t.entry` | The text of `worker.js` (8f: a check edits it to test the load) |
| `t.url`, `t.mfDir` | The URL of the worker (a WebSocket of Node connects to it, 8f part 3), and the miniflare package (its `ws` package: the WebSocket echo server of `checks/websocket.mjs`) |
| `t.start(opts, entry)` | A second Miniflare with the same modules, only the options `opts` (no options of the check files), and `entry` (default `t.entry`) as the entry file. The check calls `ready` and `dispose` (8f: an old compatibility date, a load that must fail). |
| `t.modules`, `t.startMiniflare(options)` | For a check that needs more workers (the Tail Worker, 8f): the module list of the app worker, and a new Miniflare with the same date, flags and `cf`. Each worker of a `workers` list needs its own `modulesRoot`, `compatibilityDate` and flags (without them the app worker fails at its first event: no `FinalizationRegistry`). |

A check can call the `queue` handler of the worker directly (`(await t.mf.getWorker()).queue(name, messages)`): the answer has `explicitAcks` (ids), `retryMessages` (`{ msgId, delaySeconds }`), `ackAll`, `retryBatch` and `outcome`. `/cdn-cgi/local/email` and `/cdn-cgi/local/scheduled` work (`unsafeTriggerHandlers` in `run.mjs`).

Local facts: Miniflare 5 takes the V4 options through `convertV4MiniflareOptions` (the runner does it). `request.cf` is the object in `run.mjs` (the placeholder of Miniflare with no `metroCode`), so the run needs no network. Storage is in memory: each run starts empty. `port: 0`: Miniflare takes a free port, so a run does not clash with the workerd tests.

## Add a module

Example: `D1` with a binding `DB`.

1. `conformance/D1Routes.roc`: a type module `D1Routes :: [].{ route! : Request, List(Str) => Response }`, one route for each function and for each `Io` twin (`["all"]`, `["all_io"]`, ...). Import the module from the platform (`import pf.D1`). Give a text that shows the result, for example `Str.inspect` of the `Try`.
2. `conformance/app.roc`: one `import D1Routes` line, and one line in the `match`: `["d1", .. as rest] => D1Routes.route!(req, rest)`.
3. `conformance/checks/d1.mjs`: `export const options = { d1Databases: ['DB'] }` (the Miniflare V4 option of the binding: `r2Buckets`, `kvNamespaces`, `bindings`, `ratelimits`, ...) and `export const checks = [['d1 all!', async (t) => answer(await t.get('/d1/all'), '...')], ...]`. Arrays of options from two files are joined, objects are merged, and a name in two files is an error. Name each check `<module> <function>`, so the filter of `run.mjs` and the revert list can find it.
4. `conformance/reverts.mjs`: one `R(...)` line for each revert of the plan (for each module, a wrong JS method name in one function: its route fails). A Roc edit is in `bench/platform/<Module>.roc`, the copy that the app uses.
5. Run `node conformance/run.mjs` and `node conformance/reverts.mjs <module>`.

Two agents that add modules at the same time touch `app.roc` (two lines each) and `reverts.mjs` (their lines). The other files are new.
