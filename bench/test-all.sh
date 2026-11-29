#!/usr/bin/env bash
# Build everything and run every test of the platform, each with `timeout 600` (the build steps: 1800 or 3600). One line for each test:
# the exit code and the name. Exit 1 when one fails.
# Env: ZIG (Zig 0.17, required), WORKERD (the workerd binary, required), ROC (default: bench/get-roc.sh).
# `bench/build.sh` copies the glue of its compiler into host/: the step after the build checks that
# host/roc_platform_abi.zig is still the glue of the pinned nightly (as at the start).
# The data-first module of bench/layout-test.mjs is the committed bench/fixtures/data-first-10-09.wasm.
set -uo pipefail
cd "$(dirname "$0")/.."
: "${ZIG:?set ZIG to the Zig 0.17 binary}"
: "${WORKERD:?set WORKERD to the workerd binary}"
export ZIG WORKERD
rc=0
step() { # name, command...
  local name=$1
  shift
  timeout "${STEP_TIMEOUT:-600}" "$@" > ".cache/test-all-$$.log" 2>&1
  local code=$?
  printf '%3d  %s\n' "$code" "$name"
  # The FAIL lines first: a long run (conformance) can have its one failure far above the last 15 lines.
  if [ "$code" -ne 0 ]; then rc=1; { grep -E '^FAIL ' ".cache/test-all-$$.log" | head -n 10; tail -n 15 ".cache/test-all-$$.log"; } | sed 's/^/     | /'; fi
}
mkdir -p .cache
glue0=$(cat host/roc_platform_abi.zig | md5sum)
# The builds get 1800 s: with nightly 11-06 on a CI runner, bench/build.sh went over 600 s (release 0.0.8, exit 124).
# With nightly 11-27 each app takes 30 s to 90 s and the conformance app 6 min (1,111 s for bench/build.sh on a
# machine with 24 cores), so the build gets 3600 s.
STEP_TIMEOUT=3600 step "build (bench/build.sh, layout check of the outputs)" bench/build.sh
step "scripts/check-packages-test.sh (B1: each package of the platform header is an https:// URL)" scripts/check-packages-test.sh
step "glue is the glue of the pinned nightly (as at the start)" test "$(cat host/roc_platform_abi.zig | md5sum)" = "$glue0"

step "exports-test.mjs (7a: the two export lists, requests on the production build)" node bench/exports-test.mjs bench/out/app_prod.wasm bench/out/app.wasm
step "alloc-test.sh (allocator, grow.mjs, counters.mjs)" bench/alloc-test.sh
step "node-test.mjs" node bench/node-test.mjs bench/out/app.wasm
step "layout-test.mjs (1b: a data-first module throws at the first event, no fallback)" node bench/layout-test.mjs bench/out/app.wasm
step "overflow-test.mjs" node bench/overflow-test.mjs bench/out/app_deep.wasm
step "strloop-test.mjs" node bench/strloop-test.mjs bench/out/app_strloop.wasm
for t in log-test oom-test wait-test trapclean-test tasktable-test deadline-test oneinstance-test resume-test; do
  step "$t.mjs" node "bench/$t.mjs" bench/out/app.wasm
done
for w in 16 256 4096; do step "wild.mjs $w" node bench/wild.mjs bench/out/app.wasm "$w"; done
for t in checkheap-test checkevery-test; do step "$t.mjs" node "bench/$t.mjs" bench/out/app.wasm; done
step "stack-test.mjs" node bench/stack-test.mjs bench/out/app_stack.wasm
step "tasks-test.mjs" node bench/tasks-test.mjs
step "cpu-test.mjs" node bench/cpu-test.mjs
step "cancel-test.mjs (--expose-gc)" node --expose-gc --no-concurrent-sparkplug --no-concurrent-recompilation bench/cancel-test.mjs bench/out/app.wasm
step "signal-workerd.mjs" node bench/signal-workerd.mjs
# Memory (PLAN.md 4b to 4e)
step "budget-test.mjs (4b, 4c, 4d, 4e; --expose-gc)" node --expose-gc --no-concurrent-sparkplug --no-concurrent-recompilation bench/budget-test.mjs bench/out/app.wasm
# The two flags: without them `process.exit` hangs in about 1 of 12 runs (a V8 shutdown deadlock, PLAN.md 8e).
step "budget-workerd.mjs (4e)" node bench/budget-workerd.mjs
# Log lines, counters, the idle reset (PLAN.md 4g, 4h, 4j). The allocator part (counters.mjs, grow.mjs) is in alloc-test.sh.
step "events-test.mjs (4g, M11 lines and counters; trap in task_cancel)" node bench/events-test.mjs bench/out/app.wasm
step "idle-test.mjs (4h leak counter, 4j idle reset, 12e suspect)" node bench/idle-test.mjs bench/out/app.wasm
# JS shim (PLAN.md 9a, 9b)
step "handler-test.mjs (9a: makeHandler, options, resumeCheck off on the production build)" node bench/handler-test.mjs bench/out/app.wasm bench/out/app_prod.wasm
step "context-test.mjs (9b: the context of each task)" node bench/context-test.mjs bench/out/app.wasm
step "context-workerd.mjs (9b)" node bench/context-workerd.mjs
# rows.json is a generated fixture (git-ignored): make it in a fresh checkout.
[ -f research/api-probe/cbor/rows.json ] || node research/api-probe/cbor/cbor-test.mjs >/dev/null
step "cbor-js-test.mjs (8a: JS codec, RFC 8949 vectors, J1 to J7, refs, Packed, fuzz)" node bench/cbor-js-test.mjs
# The bridge (PLAN.md 8a)
step "cbor_test.zig (8a: the Zig codec, native: HD5 fuzz, HD6, HD7)" sh -c 'cd host && "$ZIG" test cbor_test.zig'
step "cbor-wasm-test.mjs (8a: the Zig codec in the wasm32 host: HD5 corpus, HD6 live bytes, same bytes as JS)" node bench/cbor-wasm-test.mjs bench/out/app.wasm
step "hd4-test.mjs (8a: HD4, the Zig decoder against the Roc oracle bench/hd4/oracle.roc)" node bench/hd4-test.mjs bench/out/app.wasm
step "program-test.mjs (8a: the program interpreter, the result block, pf)" node bench/program-test.mjs
step "bridge-test.mjs (8a: the bridge with app_bridge.wasm: refs, Par, Race, OP7, pf, pins, Packed, status 4, 10c)" node bench/bridge-test.mjs bench/out/app_bridge.wasm
step "bridge-workerd.mjs (8a in workerd)" node bench/bridge-workerd.mjs
# Events (PLAN.md 8b, first half)
# Exit 2 (warnings only) is a pass: the 43 warnings "duplicate definition" of nightly 2026-11-27.
step "roc test platform/main.roc (8b: the pure expects of the platform modules)" env ROC_CACHE_DIR="$PWD/.cache/roc" XDG_CACHE_HOME="$PWD/.cache" bash -c '"$0" test platform/main.roc || [ $? -eq 2 ]' "${ROC:-$(bench/get-roc.sh)}"
step "entry-test.mjs (8b: makeHandler class, Worker, Request, Response, Body, cron rules, Other, crash text; Node)" node bench/entry-test.mjs bench/out/app_events.wasm
step "bindings-test.mjs (8h wave B: bindings and crons of Worker.new, checks at load; Node)" node bench/bindings-test.mjs bench/out
step "envread-test.mjs (N7: the dev-mode warning of an undeclared binding; Node)" node bench/envread-test.mjs bench/out
step "cli-test.mjs (8h wave B: roc-cloudflare-workers sync, sync --check, --force, the shim import)" node bench/cli-test.mjs bench/out
step "stats-test.mjs (the option stats: the header x-roc-stats; Node)" node bench/stats-test.mjs bench/out/app_prod.wasm
step "replay build (research/alloc/replay/build.sh port: the allocator of the platform)" research/alloc/replay/build.sh port
step "trace-test.mjs (the option trace on the trace host, replayed on the platform allocator; Node)" node bench/trace-test.mjs bench/out/app_trace.wasm bench/out/app_prod.wasm research/alloc/out/replay_port.wasm
step "test-helper/trace-env-test.mjs (CFW_TEST_TRACE: the trace of an app under startApp, in Miniflare)" node test-helper/trace-env-test.mjs bench/out/app_trace.wasm research/alloc/out/replay_port.wasm
step "trap-test.mjs (on_trap: the table, the cause of each failure, retry-after, no export after the trap; Node)" node bench/trap-test.mjs bench/out
step "iface-test.mjs (MODULES.md 3: interface names in the manifest, checkManifest errors)" node bench/iface-test.mjs bench/out
step "sync-cross-test.mjs (MODULES.md 3: sync checks the links to other Workers of the repo)" node bench/sync-cross-test.mjs bench/out
step "entry-workerd.mjs (8b in workerd: the scheduled path of Miniflare, a queue event as Other)" node bench/entry-workerd.mjs
# Streams, respond!, the context of a task (PLAN.md 8b second half, 9c, 10a, 10b)
step "stream-test.mjs (8b, 9c, 10a, 10b: stream bodies, respond!, pass_through!, writer!, compress!, wait_until!; Node)" node bench/stream-test.mjs bench/out/app_stream.wasm
step "stream-workerd.mjs (8b, 9c, 10a, 10b in workerd: 50 MB bodies, BodyErr after respond!, waitUntil, the client goes away)" node bench/stream-workerd.mjs
# Native (PLAN.md 8e)
step "native_test.zig (8e: zstd, BLAKE3, SHA-256, the handle table; native)" "$ZIG" test --dep zstd_dec -Mroot=hostlib/native/native_test.zig -Mzstd_dec=hostlib/zstd/decompress.zig --cache-dir .cache/native-test
step "native-test.mjs (8e: Native in app_native.wasm: decode, limit, hashes, stream, handles, other task, end of task, OOM, deep stack)" node bench/native-test.mjs bench/out/app_native.wasm
# Phase A modules (PLAN.md 8c, 8d): the conformance app in Miniflare, and the must-not-compile checks of `Secret`
step "conformance/run.mjs (8c, 8d: a route for each function and Io twin in Miniflare)" node conformance/run.mjs bench/out/conformance.wasm
step "conformance/must-not-compile.sh (8c: a Secret in Log fields and in a CBOR encode does not compile)" conformance/must-not-compile.sh
step "conformance/tmpdir-test.sh (8f: run.mjs leaves no temp dir: a normal run, FAIL start, SIGTERM)" conformance/tmpdir-test.sh bench/out/conformance.wasm
step "memo-roundtrip/dev-check.sh (the memo checks in a --opt=dev build, roc-cbor 0.2.3, roc#12782)" research/memo-roundtrip/dev-check.sh
STEP_TIMEOUT=3600 step "stack-modes.sh (the stack of speed, size and dev builds: 1 MiB, 1 MiB, 2 MiB; a value nested 50 levels deep in dev)" bench/stack-modes.sh bench/out/conformance.wasm
# The test helper (research/design-notes/test-helper.md 7, 10): examples/hello and test-helper/app on the production host
# (platform/targets/wasm32/host.wasm, made by bench/build.sh), in Miniflare.
th=.cache/test-helper
mkdir -p "$th"
roc_bin=${ROC:-$(bench/get-roc.sh)}
# Exit 2 (warnings only) is a pass: the platform has 43 warnings "duplicate definition" with nightly 2026-11-27.
STEP_TIMEOUT=1800 step "build examples/hello and test-helper/app (production host)" env ROC_CACHE_DIR="$PWD/.cache/roc" XDG_CACHE_HOME="$PWD/.cache" bash -c 'b() { "$0" build --target=wasm32 --no-cache --output="$1" main.roc || [ $? -eq 2 ]; }; cd examples/hello && b "$1" && cd ../../test-helper/app && b "$2"' "$roc_bin" "$PWD/$th/hello.wasm" "$PWD/$th/helper.wasm"
step "test-helper/wrapenv-test.mjs (S2: wrapEnv for each event kind; Node)" node test-helper/wrapenv-test.mjs "$th/helper.wasm"
step "test-helper/count-test.mjs (S3: the count rules TH6, TH16; Node)" node test-helper/count-test.mjs
step "test-helper/helper-test.mjs (S4 to S6: startApp, reset, H1 to H11, in Miniflare)" node test-helper/helper-test.mjs "$th/hello.wasm" "$th/helper.wasm"
step "test-helper/helper-tmpdir.sh (H8: SIGTERM and SIGINT remove the run dirs)" test-helper/helper-tmpdir.sh "$th/helper.wasm"
rm -f ".cache/test-all-$$.log"
[ "$rc" -eq 0 ] && echo "ALL PASS" || echo "FAIL"
exit "$rc"
