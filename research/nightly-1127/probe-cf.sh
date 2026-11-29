#!/usr/bin/env bash
# The build that does not finish (README.md 3): a copy of the platform in research/nightly-1127/rp/ where the event
# `tail` parses `List(Request.Cf)` (the derived parser of 17 `Try` fields), and the small app rp_app.roc on it.
# Usage: ROC=<roc> research/nightly-1127/probe-cf.sh [seconds, default 120]. Exit 124: the build did not finish.
set -uo pipefail
cd "$(dirname "$0")/../.."
d=research/nightly-1127/rp
rm -rf "$d"; mkdir -p "$d"; cp -r platform/* "$d/"
python3 - "$d/Entry.roc" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p).read()
out = []
for line in s.split('\n'):
    m = re.match(r'\t\t\tText\("(\w+)"\) => ', line)
    if m and m.group(1) != 'tail':
        line = '\t\t\tText("' + m.group(1) + '") => crash "x"'
    out.append(line)
s = '\n'.join(out)
a = '''		items : Try(List(Worker.TraceItem), _)
		items = Cbor.parse(bytes)
		match items {
			Ok(list) => list'''
assert a in s
s = s.replace(a, '''		items : Try(List(Request.Cf), _)
		items = Cbor.parse(bytes)
		match items {
			Ok(_) => crash "probe"''')
open(p, 'w').write(s)
PY
mkdir -p .tmp/out
time timeout "${1:-120}" "$ROC" build --opt=speed --target=wasm32 --no-cache --output=.tmp/out/rp.wasm research/nightly-1127/rp_app.roc > .tmp/out/rp.log 2>&1
echo "exit $?"
