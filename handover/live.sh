#!/usr/bin/env bash
# Live version for the sheet. Read only: asks GitHub through `gh`, changes nothing, no git.
# Prints the commit of the last successful Deploy run, from any branch, manual runs included.
# The Worker does not report its own version, so this is the last successful deploy, not proof
# of what is serving now. Prints nothing and exits non-zero when there is none or the answer is bad.
set -euo pipefail
raw="$(gh run list --workflow Deploy --status success --limit 1 --json headSha)" \
  || { echo "could not read the Deploy runs" >&2; exit 5; }
printf '%s' "$raw" | python3 -I -c '
import json, re, sys
d = json.load(sys.stdin)
if not isinstance(d, list) or not d or not re.fullmatch(r"[0-9a-f]{40}", str(d[0].get("headSha", ""))):
    sys.exit(1)
print(d[0]["headSha"])
' || { echo "no successful Deploy run found" >&2; exit 5; }
