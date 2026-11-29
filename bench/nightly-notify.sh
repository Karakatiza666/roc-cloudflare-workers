#!/usr/bin/env bash
# The issue of a failed nightly check (.github/workflows/nightly-layout.yml, step "Notify").
# It opens at most one issue in each period of ISSUE_PERIOD_DAYS days. A failure in the same period does nothing:
# no new issue and no comment. The failed run stays red in the Actions tab.
# The issues of the period: each issue (open or closed) with a title that starts with "Nightly check failed:",
# created in the last ISSUE_PERIOD_DAYS days. A closed issue counts too, so a close does not open a new one at once.
# Usage: bench/nightly-notify.sh <tag> <run url>. Env: ISSUE_PERIOD_DAYS (a number of days), GH_TOKEN for `gh`.
# Optional env NOW (seconds since 1970) for a test: the time of the check.
set -euo pipefail
cd "$(dirname "$0")/.."
tag=${1:?usage: bench/nightly-notify.sh <tag> <run url>}
run_url=${2:?usage: bench/nightly-notify.sh <tag> <run url>}
days=${ISSUE_PERIOD_DAYS:?ISSUE_PERIOD_DAYS is not set}
case "$days" in '' | *[!0-9]*) echo "ISSUE_PERIOD_DAYS must be a whole number of days, not '$days'" >&2; exit 1 ;; esac
prefix='Nightly check failed:'
now=${NOW:-$(date -u +%s)}
since=$(date -u -d "@$((now - days * 86400))" +%Y-%m-%dT%H:%M:%SZ)
# ISO 8601 UTC times compare as text.
recent=$(gh issue list --state all --limit 100 --json number,title,createdAt \
  -q "[.[] | select((.title | startswith(\"$prefix\")) and .createdAt >= \"$since\")] | sort_by(.createdAt) | last | .number // empty")
if [ -n "$recent" ]; then
  echo "Issue #$recent was opened in the last $days days (since $since): no new issue for $tag."
  exit 0
fi
gh issue create --title "$prefix $tag" --body "Run: $run_url. If check-layout.mjs says DATA-FIRST, the platform cannot use this nightly (no fallback): open the upstream issue at roc-lang/roc. Releases keep $(cat compat/last-stack-first-nightly).

This job opens at most one issue in $days days (ISSUE_PERIOD_DAYS in .github/workflows/nightly-layout.yml). A later nightly that fails in that period opens no issue: see the runs of the workflow nightly-layout."
