#!/usr/bin/env bash
# Build a host variant (the -D options of build.zig here), put it in a copy of the platform, and build
# examples/hello/main.roc with --opt=dev on that copy. Usage: research/nightly-1127/devhost/try.sh [-Dname=value ...]
# Env: ROC, ZIG. Work dir: .tmp/devhost/ (the copy of the platform and the app).
set -uo pipefail
cd "$(dirname "$0")/../../.."
w=.tmp/devhost
rm -rf "$w" && mkdir -p "$w"
"$ZIG" build --build-file research/nightly-1127/devhost/build.zig -Droot="$PWD" "$@" || { echo "zig build failed"; exit 1; }
cp -r platform "$w/platform"
cp research/nightly-1127/devhost/zig-out/host.wasm "$w/platform/targets/wasm32/host.wasm"
sed 's#"../../platform/main.roc"#"platform/main.roc"#' examples/hello/main.roc > "$w/main.roc"
"$ROC" build --opt=dev --target=wasm32 --no-cache --output="$w/app.wasm" "$w/main.roc" > "$w/build.log" 2>&1
code=$?
echo "dev build: exit $code, host $(stat -c %s research/nightly-1127/devhost/zig-out/host.wasm) B, $(grep -m1 -E 'error|failed' "$w/build.log")"
