#!/usr/bin/env bash
# Handover check for the sheet (contract: the harness's rules/handover.md, section 8).
# Read only: it asks GitHub through `gh` and prints; it never deploys, writes or sends anything.
# Prints the head commit of the version's pull request, and only when that pull request is open,
# in this repository and aimed at main, and no Deploy run is queued, waiting or running.
# Otherwise it says why on stderr, prints nothing on stdout and exits non-zero.
# The answer is true for one moment only: a Deploy can start, or the pull request can change,
# right after it prints. It reads the pull request again after the Deploy check and refuses if
# that changed.
# Usage: handover/check.sh [branch-name-or-number]   (default: release-next)
set -euo pipefail
sel="${1:-release-next}"
die() { echo "$1" >&2; exit "${2:-1}"; }

# A branch name or a number only: no URL, no owner:branch, nothing that starts with "-".
if ! [[ "$sel" =~ ^[0-9]+$ || "$sel" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ ]]; then
  die "not a branch name or a pull request number: $sel" 2
fi

repo_url="$(gh repo view --json url -q .url)" || die "could not read this repository" 2
[ -n "$repo_url" ] || die "could not read this repository" 2

# prints: STATE SHA BASE URL (or fails when the answer is not in that shape)
read_pr() {
  local raw
  raw="$(gh pr view --json state,headRefOid,baseRefName,url -- "$sel")" || return 1
  printf '%s' "$raw" | python3 -I -c '
import json, re, sys
d = json.load(sys.stdin)
for k in ("state", "headRefOid", "baseRefName", "url"):
    if not isinstance(d.get(k), str) or not d[k] or " " in d[k]:
        sys.exit(1)
if not re.fullmatch(r"[0-9a-f]{40}", d["headRefOid"]):
    sys.exit(1)
print(d["state"], d["headRefOid"], d["baseRefName"], d["url"])
'
}

first="$(read_pr)" || die "no usable pull request found for $sel" 2
read -r state sha base url <<<"$first"
[ "$state" = "OPEN" ] || die "pull request for $sel is $state, not open" 3
[ "$base" = "main" ] || die "pull request for $sel targets $base, not main" 3
case "$url" in "$repo_url"/pull/*) ;; *) die "pull request for $sel is not in this repository" 3;; esac

# Any Deploy run that is not finished. Asked by status, so an old run that was run again is
# found however many newer runs there are. An answer that is not a list is an error.
for st in queued in_progress waiting requested pending; do
  raw="$(gh run list --workflow Deploy --status "$st" --limit 100 --json status,databaseId)" \
    || die "could not read the Deploy runs ($st)" 5
  n="$(printf '%s' "$raw" | python3 -I -c '
import json, sys
d = json.load(sys.stdin)
if not isinstance(d, list):
    sys.exit(1)
print(sum(1 for r in d if r.get("status") != "completed"))
')" || die "the Deploy runs answer was not a list ($st)" 5
  [ "$n" = "0" ] || die "a Deploy run is $st ($n)" 6
done

second="$(read_pr)" || die "could not read the pull request again" 7
[ "$second" = "$first" ] || die "the pull request changed while checking" 7

echo "$sha"
