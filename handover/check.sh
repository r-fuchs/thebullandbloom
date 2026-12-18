#!/usr/bin/env bash
# Handover check for the sheet. Read only: it never deploys, writes or sends anything.
# Prints the head commit of the version's pull request, and only when the pull request is
# open and no Deploy run is queued or running. Otherwise it prints why on stderr and exits non-zero.
# Usage: handover/check.sh [branch-or-number]   (default: release-next)
set -euo pipefail
ref="${1:-release-next}"

pr="$(gh pr view "$ref" --json state,headRefOid -q '.state + " " + .headRefOid')" || {
  echo "no pull request found for $ref" >&2; exit 2; }
state="${pr%% *}"
sha="${pr#* }"
if [ "$state" != "OPEN" ]; then
  echo "pull request for $ref is $state, not open" >&2; exit 3
fi
if ! [[ "$sha" =~ ^[0-9a-f]{40}$ ]]; then
  echo "pull request for $ref gave no commit" >&2; exit 4
fi

busy="$(gh run list --workflow Deploy --limit 20 --json status \
  -q '[.[] | select(.status != "completed")] | length')" || {
  echo "could not read the Deploy runs" >&2; exit 5; }
if [ "$busy" != "0" ]; then
  echo "a Deploy run is queued or running ($busy)" >&2; exit 6
fi

echo "$sha"
