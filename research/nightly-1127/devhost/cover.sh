#!/usr/bin/env bash
# Build a bench host variant (-D options of build.zig here, with -Dbench=true), build bench/app.roc with --opt=speed on a
# copy of the bench platform, and print which data segments the sum of constant data covers (const-cover.mjs).
# Usage: research/nightly-1127/devhost/cover.sh [-Dname=value ...]. Env: ROC, ZIG.
set -uo pipefail
cd "$(dirname "$0")/../../.."
w=.tmp/devcover
rm -rf "$w" && mkdir -p "$w/bench"
"$ZIG" build --build-file research/nightly-1127/devhost/build.zig -Droot="$PWD" -Dbench=true "$@" || { echo "zig build failed"; exit 1; }
cp -r bench/platform "$w/bench/platform"
cp research/nightly-1127/devhost/zig-out/host.wasm "$w/bench/platform/targets/wasm32/host.wasm"
cp bench/app.roc "$w/bench/app.roc"
"$ROC" build --opt=speed --target=wasm32 --no-cache --output="$w/app.wasm" "$w/bench/app.roc" > "$w/build.log" 2>&1
echo "speed build: exit $?"
node research/nightly-1127/const-cover.mjs "$w/app.wasm" | tail -1 | tr ' ' '\n' | head -12 | tr '\n' ' '; echo
