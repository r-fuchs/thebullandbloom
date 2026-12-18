#!/usr/bin/env bash
# Tests handover/check.sh and the Live version command against stand-ins: a fake gh and a local
# bare repository. No network, no real service.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat > "$tmp/bin/gh" <<'FAKE'
#!/usr/bin/env bash
# fake gh: answers from environment variables, records nothing, touches nothing
case "$1 $2" in
  "pr view")  [ -n "${FAKE_PR_FAIL:-}" ] && exit 1; echo "${FAKE_PR}";;
  "run list") [ -n "${FAKE_RUNS_FAIL:-}" ] && exit 1; echo "${FAKE_RUNS:-0}";;
  *) echo "unexpected gh call: $*" >&2; exit 99;;
esac
FAKE
chmod +x "$tmp/bin/gh"
SHA=0123456789abcdef0123456789abcdef01234567
fails=0
expect() { # name, expected exit (0 or nonzero), expected stdout, then env assignments
  local name="$1" want="$2" out="$3"; shift 3
  local got rc
  got="$(env PATH="$tmp/bin:$PATH" "$@" "$here/check.sh" release-next 2>/dev/null)"; rc=$?
  if { [ "$want" = 0 ] && [ $rc -eq 0 ] && [ "$got" = "$out" ]; } || { [ "$want" != 0 ] && [ $rc -ne 0 ] && [ -z "$got" ]; }; then
    echo "ok   $name"
  else echo "FAIL $name (exit $rc, output '$got')"; fails=$((fails+1)); fi
}
expect "open pull request, nothing running prints the commit" 0 "$SHA" FAKE_PR="OPEN $SHA" FAKE_RUNS=0
expect "a Deploy run is queued or running"        1 "" FAKE_PR="OPEN $SHA" FAKE_RUNS=1
expect "pull request is closed"                   1 "" FAKE_PR="CLOSED $SHA" FAKE_RUNS=0
expect "pull request is merged"                   1 "" FAKE_PR="MERGED $SHA" FAKE_RUNS=0
expect "no commit in the answer"                  1 "" FAKE_PR="OPEN nonsense" FAKE_RUNS=0
expect "no pull request found"                    1 "" FAKE_PR_FAIL=1 FAKE_RUNS=0
expect "Deploy runs cannot be read"               1 "" FAKE_PR="OPEN $SHA" FAKE_RUNS_FAIL=1

# Live version: the command written on the sheet, against a local bare repository.
cmd="$(grep -m1 '^Live version:' "$here/../AGENTS.md" | sed 's/^[^`]*`\([^`]*\)`.*/\1/')"
git init -q --bare "$tmp/origin.git"
git clone -q "$tmp/origin.git" "$tmp/work" 2>/dev/null
( cd "$tmp/work" && git checkout -q -b main && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m one \
  && git push -q origin main )
tip="$(git -C "$tmp/work" rev-parse HEAD)"
got="$(cd "$tmp/work" && bash -c "$cmd")"
if [ "$got" = "$tip" ]; then echo "ok   Live version prints the tip of main"; else echo "FAIL Live version ('$got' vs '$tip')"; fails=$((fails+1)); fi
[ $fails -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
