# The port to nightly 2026-11-27 (release 0.0.11)

Question: why does the job `nightly-layout` fail on each nightly from 2026-11-07, and what makes the platform build with `nightly-2026-11-27-f79ae91` (the newest on 2026-11-29)?

## 1. The causes, by nightly

From the logs of the job (`gh api repos/Karakatiza666/roc-cloudflare-workers/actions/jobs/<id>/logs`). Each later cause hid under the first error of the build.

| Nightlies | First error in the job | Cause | Fix (commit) |
| --- | --- | --- | --- |
| 11-07 to 11-09 | panic `checked type key row normalization found duplicate tags` (conformance app) | A compiler bug of these nightlies. Not seen with 11-27. | none needed |
| 11-10 to 11-24 | `missing method`, `parser error type mismatch` | From 11-14 the format owns the error type of a derived parser (`missing_field`, `ParseTagUnionSpec` with 4 arguments). roc-cbor 0.5.0 and the open rows `[InvalidCbor(U64), ..errs]`, `[InvalidJson(Str), ..errs]` do not compile. | roc-cbor 0.6.0, `Cbor.Readable` and `Cbor.Error`, closed `Json.Parseable` rows |
| 11-25 to 11-27 | `invalid target configuration: minimum_memory: 0` | The field must be a multiple of 65536 from 65536. | no `minimum_memory` in the headers (the linker sizes memory, as 0 did) |
| 11-27 (after the fixes above) | panic in boxy lowering: `a generated codec called parse_tag_union, which its checked contract does not record` | A derived parse of a generic nominal union (`Rpc.Reply(ret, err)`) at type variables. `p1_reply.roc` shows it; `p2` to `p5` do not crash. | `Rpc.reply_of` reads `[Ok(ret), Err(err)]` (the same bytes) |
| 11-27 | `roc glue`: 11 errors in `host/ZigGlue.roc` | The glue platform changed. | `host/ZigGlue.roc` from roc `f79ae91` |
| 11-26, 11-27 | `roc build --opt=speed` of any app does not finish (more than 10 minutes, 1 GB, 1 CPU) | See 3 | `Worker.TraceItem` has a parser by hand |
| 11-27 | 43 warnings "duplicate definition", so each build exits 2 | A member of a nested type with the name of a member of the type around it (`D1.Session.all`, `D1.all`). The names are in different namespaces: a false warning. Repro: `research/dup-def/a/Url.roc`. | The nested types are at the top level of the file, with an alias in the block (`research/dup-def/lift.py`, probes `c`, `d`). The public names do not change. |
| 11-27 | conformance/must-not-compile.sh: `rpc_tag_bad.roc`, `rpc_infra_flat_bad.roc` compile | The annotation of a top-level constant does not constrain a call (`rpc-handler-err.md`) | `KNOWN_GAPS` in the script; annotate the handlers (README) |

## 2. The probes of the boxy panic

`roc test <file>` with the safe build (`nightly-2026-11-27-f79ae91-safe`). The files take roc-cbor 0.6.0 from `.cache/roc/packages/` by absolute path: change the path on another machine.

| File | Case | Result |
| --- | --- | --- |
| `p1_reply.roc` | `Reply(ret, err) := [Ok(ret), Err(err)]` with `parser_for : _`, parsed in a function with `where [ret.Cbor.Readable, err.Cbor.Readable]` | panic (boxy lowering) |
| `p2_mono.roc` | `Reply := [Ok(Str), Err(Str)]`, no type variables | pass |
| `p3_plain.roc` | the structural union `[Ok(Str), Err(Str)]` | pass |
| `p4_generic_concrete.roc` | `Reply(ret, err)` at `Reply(Str, Str)` | pass |
| `p5_where_plain.roc` | the structural union in the `where` function of `p1` | pass |

## 3. The build that does not finish

A debug build of the compiler under `gdb` (stopped after 120 s) is in `lambda_solved.instances.Discovery.visitGroup` / `instancesEqual` / `memberTrial` (`checked_pipeline.prepareMonotypeToSolved`), the lambda-set solver. The same build with `--specialize=no` finished in 21 s.

`probe-cf.sh` reproduces it: a copy of the platform where the event `tail` parses `List(Request.Cf)`, the derived parser of a record of 17 `Try(_, [Missing])` fields and one `Bool`. It does not finish in 90 s. The same copy with a record of 4 to 9 `Try(Str, [Missing])` fields finishes in 27 s to 79 s (on a machine with a load of 60; the times are not exact). The fetch path alone takes 6 s.

The fix: the parser of `Worker.TraceItem` reads `cf` as a `Cbor.Value` and makes `Request.Cf` from the map (`cf_of_value`). The API and the bytes do not change. An app that parses a record with many `Try` fields with `Cbor.parse` can get the same slow build: that is an upstream issue (not opened).

## 4. Open items for the upstream issues

| Item | Repro |
| --- | --- |
| Boxy lowering panic on a generic nominal union parser | `p1_reply.roc` |
| A false "duplicate definition" for a member of a nested type | `research/dup-def/a/Url.roc` (`roc check`: 1 warning) |
| The annotation of a top-level constant does not constrain a call | `rpc-err/D.roc`; issue text in `rpc-handler-err.md` |
| The lambda-set solver does not finish on a record of many `Try` fields | `probe-cf.sh` |
| (fixed in the platform) `--opt=dev` of an app: `Preparing the host for a wasm dev build failed: InvalidSection` | A PIC host (section 5). Not an upstream bug if the compiler only takes non-PIC objects; an issue can ask for a clear message. |

## 5. The dev build and the PIC host

From nightly 2026-11-27 a `--opt=dev` build to wasm32 reads the host object as an image (`src/backend/wasm/ObjectImage.zig`,
"Wasm fast dev link"). It gave `Preparing the host for a wasm dev build failed: InvalidSection` for each app.
`devhost/try.sh` builds a host variant (`devhost/build.zig`) into a copy of the platform and makes a dev build of
`examples/hello`. `wasm-sections.mjs` lists the sections, the imports by kind and the relocations.

| Host variant | Size | Dev build |
| --- | --- | --- |
| as `build.zig` was (`.pic = true`) | 1,036,695 B | InvalidSection |
| no debug info (`-Dstrip=true`) | 1,036,695 B | InvalidSection |
| no simd128 | 1,570,643 B | InvalidSection |
| no function and data sections | 1,594,924 B | InvalidSection |
| `.pic = false` | 1,585,167 B (with debug info) | exit 0 |
| `.pic = false`, no debug info | 1,030,491 B | exit 0 |

The PIC object imports the globals `__memory_base`, `GOT.mem.__stack_high`, `GOT.mem.__global_base` and
`GOT.mem.__data_end`, and its code has `MEMORY_ADDR_REL_SLEB` relocations (742) and more `GLOBAL_INDEX_LEB` relocations
(749, not 228). The non-PIC object has none of these. The fix: `build.zig` builds the host with `.pic = false`. Nothing in
the history of `build.zig` gives a reason for PIC (it was in the first commit).

## 6. The sum of constant data with the host that is not PIC

With `.pic = false`, bench/checkevery-test.mjs failed (case C: a write into the Roc literal "http://echo/f?id=" was not
found by the heap check). `const-cover.mjs` flips the first byte of each data segment and calls `check_heap`;
`devhost/cover.sh` builds bench/app.roc on a host variant and runs it.

| Host | Data segments in the sum (check 12) | End of the range |
| --- | --- | --- |
| PIC | 0 to 68 (all of `.rodata`) | after the Roc literals |
| not PIC | 0 and 1 only | 1050352: the allocator `vtable` (and the Roc host table) |
| not PIC, `rodataEnd` without the two tables | 0 to 68 | 1051100 and after (as PIC) |

`rodataEnd()` (host/host.zig) is the lowest host global with a start value. Two of these globals are constant tables
of function pointers: the Roc host table (`ROC_HOST`) and the allocator `vtable`. With the non-PIC host the linker puts
them before the `.rodata` of Roc. `constSum` sums both tables on their own, so they are not in the minimum now.
