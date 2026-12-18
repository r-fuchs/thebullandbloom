#!/usr/bin/env bash
# Live version for the sheet. Read only: asks GitHub through `gh`, changes nothing, no git.
# Looks at the Deploy run that FINISHED most recently (any branch, manual runs included, a run
# that was run again counts when it finished). If that run succeeded, prints its commit.
# Otherwise prints nothing and exits non-zero: the workflow publishes before its health check,
# so a failed run may have gone live. The Worker does not report its own version, so even a
# printed commit is the last deploy that finished, not proof of what is serving.
set -euo pipefail
raw="$(gh run list --workflow Deploy --status completed --limit 100 \
  --json status,conclusion,headSha,updatedAt)" \
  || { echo "could not read the Deploy runs" >&2; exit 5; }
printf '%s' "$raw" | python3 -I -c '
import json, re, sys
d = json.load(sys.stdin)
if not isinstance(d, list) or not d:
    print("no finished Deploy run found", file=sys.stderr); sys.exit(5)
for r in d:
    if not isinstance(r.get("updatedAt"), str) or not r["updatedAt"]:
        print("a Deploy run has no finish time", file=sys.stderr); sys.exit(5)
last = max(d, key=lambda r: r["updatedAt"])
if last.get("conclusion") != "success":
    print("the last deploy did not finish cleanly, so what is live is not known", file=sys.stderr); sys.exit(6)
if not re.fullmatch(r"[0-9a-f]{40}", str(last.get("headSha", ""))):
    print("the last deploy has no usable commit", file=sys.stderr); sys.exit(5)
print(last["headSha"])
'
