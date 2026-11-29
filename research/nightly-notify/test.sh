#!/usr/bin/env bash
# Dry run of bench/nightly-notify.sh with a fake `gh`: no real issue is made. Usage: research/nightly-notify/test.sh
# The fake `gh issue list` prints the JSON of $FAKE_ISSUES through jq (the -q filter); `gh issue create` writes its
# arguments to $FAKE_LOG. Each case gives the time NOW, the issues, and the expected result.
set -uo pipefail
cd "$(dirname "$0")/../.."
work=${TMPDIR:-.tmp}/nightly-notify-test
rm -rf "$work"; mkdir -p "$work/bin"
cat > "$work/bin/gh" <<'GH'
#!/usr/bin/env bash
if [ "$1 $2" = "issue list" ]; then
  q=; while [ $# -gt 0 ]; do [ "$1" = -q ] && q=$2; shift; done
  jq -r "$q" "$FAKE_ISSUES"; exit
fi
if [ "$1 $2" = "issue create" ]; then printf '%s\n' "$@" > "$FAKE_LOG"; echo "https://example.invalid/issues/99"; exit; fi
if [ "$1 $2" = "issue comment" ]; then echo comment >> "$FAKE_LOG.comment"; exit; fi
echo "fake gh: unexpected: $*" >&2; exit 3
GH
chmod +x "$work/bin/gh"
fail=0; n=0
# now: 2026-11-29T12:00:00Z
now=$(date -u -d 2026-11-29T12:00:00Z +%s)
check() { # name, days, issues json, expected: create|none
  n=$((n+1))
  printf '%s' "$3" > "$work/issues.json"; rm -f "$work/create.log" "$work/create.log.comment"
  out=$(PATH="$work/bin:$PATH" FAKE_ISSUES="$work/issues.json" FAKE_LOG="$work/create.log" NOW=$now ISSUE_PERIOD_DAYS=$2 \
    timeout 20 bench/nightly-notify.sh nightly-2026-11-27-f79ae91 https://example.invalid/run/1 2>&1); rc=$?
  got=none; [ -f "$work/create.log" ] && got=create
  [ -f "$work/create.log.comment" ] && got="$got+comment"
  if [ $rc -eq 0 ] && [ "$got" = "$4" ]; then echo "ok   $1"; else echo "FAIL $1: exit $rc, got $got, want $4: $out"; fail=1; fi
}
other='{"number":3,"title":"Other bug","createdAt":"2026-11-28T00:00:00Z"}'
check 'no issues: create' 7 '[]' create
check 'only another title: create' 7 "[$other]" create
check 'failure issue 2 days ago: none' 7 '[{"number":22,"title":"Nightly check failed: nightly-2026-11-27-f79ae91","createdAt":"2026-11-27T12:00:00Z"}]' none
check 'failure issue 8 days ago: create' 7 '[{"number":12,"title":"Nightly check failed: nightly-2026-11-20-3b29392","createdAt":"2026-11-21T11:59:59Z"}]' create
check 'exactly 7 days ago: none' 7 '[{"number":12,"title":"Nightly check failed: x","createdAt":"2026-11-22T12:00:00Z"}]' none
check 'period 1, issue 2 days ago: create' 1 '[{"number":22,"title":"Nightly check failed: x","createdAt":"2026-11-27T12:00:00Z"}]' create
check 'period 30, issue 20 days ago: none' 30 '[{"number":5,"title":"Nightly check failed: x","createdAt":"2026-11-09T12:00:00Z"}]' none
# A closed issue counts too: gh issue list --state all gives it (the fake gives all that it has).
check 'many old and one new: none' 7 "[$other,{\"number\":5,\"title\":\"Nightly check failed: a\",\"createdAt\":\"2026-11-07T12:00:00Z\"},{\"number\":21,\"title\":\"Nightly check failed: b\",\"createdAt\":\"2026-11-26T16:00:00Z\"}]" none
# A bad period is an error, not a silent issue.
n=$((n+1))
if PATH="$work/bin:$PATH" FAKE_ISSUES="$work/issues.json" FAKE_LOG="$work/create.log" ISSUE_PERIOD_DAYS=seven timeout 20 bench/nightly-notify.sh t u >/dev/null 2>&1; then echo "FAIL bad period accepted"; fail=1; else echo "ok   bad period: exit 1"; fi
# The created issue has the title of the tag.
check 'title' 7 '[]' create
grep -qx 'Nightly check failed: nightly-2026-11-27-f79ae91' "$work/create.log" && echo "ok   title text" || { echo "FAIL title text"; cat "$work/create.log"; fail=1; }
echo "$n cases"; [ $fail = 0 ] && echo "ALL PASS" || { echo "FAILED"; exit 1; }
