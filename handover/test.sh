#!/usr/bin/env bash
# Tests handover/check.sh and handover/live.sh against stand-ins only.
# Nothing from the sheet is run. The test asserts the two sheet lines are exactly the expected
# commands, then runs the scripts themselves from a throwaway copy, with a clean environment, a
# throwaway home, no global git settings, and fake gh, git, curl and wrangler first and only on
# the path. The fakes answer from files; git, curl and wrangler record a call and fail. The log of
# forbidden calls is never cleared and is checked after every case.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home" "$tmp/state" "$tmp/work/handover"
cp "$here/check.sh" "$here/live.sh" "$tmp/work/handover/"
: > "$tmp/forbidden"
pydir="$(dirname "$(command -v python3)")"
SHA=0123456789abcdef0123456789abcdef01234567
SHA2=fedcba9876543210fedcba9876543210fedcba98
URL=https://github.com/example/shop

cat > "$tmp/bin/gh" <<'FAKE'
#!/usr/bin/env bash
# fake gh: checks what it is asked, answers from files in $FAKE_STATE, changes nothing
S="$FAKE_STATE"
case "$1 $2" in
  "repo view") cat "$S/repo_url";;
  "pr view")
    case " $* " in *" -- "*) ;; *) echo "fake gh: pr view without --" >&2; exit 98;; esac
    echo "pr view" >> "$S/calls"
    n=$(( $(cat "$S/pr_reads" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$S/pr_reads"
    if [ "$n" -ge 2 ] && [ -f "$S/pr2" ]; then cat "$S/pr2"; else cat "$S/pr"; fi;;
  "api repos/{owner}/{repo}/compare/main..."*) cat "$S/compare";;
  "run list")
    wf=""; st=""; prev=""
    for a in "$@"; do
      [ "$prev" = "--workflow" ] && wf="$a"
      [ "$prev" = "--status" ] && st="$a"
      prev="$a"
    done
    [ "$wf" = "Deploy" ] || { echo "fake gh: wrong workflow '$wf'" >&2; exit 97; }
    case "$st" in queued|in_progress|waiting|requested|pending|completed) ;;
      *) echo "fake gh: unexpected status '$st'" >&2; exit 96;; esac
    [ -f "$S/fail_runs" ] && exit 1
    if [ -f "$S/runs_$st" ]; then cat "$S/runs_$st"; else echo "[]"; fi;;
  *) echo "fake gh: unexpected call: $*" >&2; exit 99;;
esac
FAKE
for t in git curl wrangler; do
  printf '#!/usr/bin/env bash\necho "%s $*" >> "%s"\nexit 99\n' "$t" "$tmp/forbidden" > "$tmp/bin/$t"
done
chmod +x "$tmp/bin/"*

fails=0; seen=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails+1)); }
after_case() { # the forbidden log must not have grown during this case
  local n; n="$(wc -l < "$tmp/forbidden" | tr -d ' ')"
  [ "$n" -eq "$seen" ] || { bad "a forbidden call (git, curl or wrangler) happened: $(tail -1 "$tmp/forbidden")"; seen="$n"; }; }
# pr SHA STATE ISDRAFT BRANCH BASE URL FILE  (isDraft: true or false)
pr() { printf '{"state":"%s","isDraft":%s,"headRefName":"%s","baseRefName":"%s","headRefOid":"%s","url":"%s"}\n' \
        "$2" "$3" "$4" "$5" "$1" "$6" > "$tmp/state/$7"; }
reset() { rm -rf "$tmp/state"; mkdir -p "$tmp/state"; echo "$URL" > "$tmp/state/repo_url"
          echo '{"behind_by":0,"ahead_by":1}' > "$tmp/state/compare"; pr "$SHA" OPEN true release-next main "$URL/pull/28" pr; }
run() { # run script $1 with args in the throwaway copy, in a clean world
  local s="$1"; shift
  ( cd "$tmp/work" && env -i PATH="$tmp/bin:$pydir:/usr/bin:/bin" HOME="$tmp/home" FAKE_STATE="$tmp/state" \
      GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null "./handover/$s" "$@" 2>"$tmp/err" ); }
good() { local n="$1" want="$2"; shift 2; local out rc; out="$(run "$@")"; rc=$?
  { [ $rc -eq 0 ] && [ "$out" = "$want" ]; } && ok "$n" || bad "$n (exit $rc, output '$out')"; after_case; }
refused() { local n="$1"; shift; local out rc; out="$(run "$@")"; rc=$?
  { [ $rc -ne 0 ] && [ -z "$out" ]; } && ok "$n" || bad "$n (exit $rc, output '$out')"; after_case; }
C=check.sh; L=live.sh

# The sheet names exactly these commands (nothing from the sheet is run).
sheet_cmd() { grep -m1 "^$1:" "$root/AGENTS.md" | sed -n 's/^[^`]*`\([^`]*\)`.*/\1/p'; }
[ "$(sheet_cmd "Handover check")" = "handover/check.sh release-next" ] && ok "sheet: Handover check is the expected command" || bad "sheet: Handover check line"
[ "$(sheet_cmd "Live version")" = "handover/live.sh" ] && ok "sheet: Live version is the expected command" || bad "sheet: Live version line"

reset; good "open draft from release-next into main, up to date, nothing running: prints the commit" "$SHA" $C release-next
reset; good "the pull request number is accepted when it is that pull request" "$SHA" $C 28
reset; echo '[{"status":"in_progress","databaseId":1}]' > "$tmp/state/runs_in_progress"; refused "a Deploy run is running" $C release-next
for st in queued waiting requested pending; do
  reset; echo "[{\"status\":\"$st\",\"databaseId\":1}]" > "$tmp/state/runs_$st"; refused "an old Deploy run that is $st is found" $C release-next
done
reset; echo '[{"status":"completed","databaseId":1}]' > "$tmp/state/runs_queued"; good "a finished run in the answer is filtered out" "$SHA" $C release-next
reset; touch "$tmp/state/fail_runs"; refused "Deploy runs cannot be read" $C release-next
reset; echo "not json" > "$tmp/state/runs_queued"; refused "a malformed Deploy answer is an error" $C release-next
reset; echo "" > "$tmp/state/runs_queued"; refused "an empty Deploy answer is an error" $C release-next
reset; echo '{"a":1}' > "$tmp/state/runs_queued"; refused "an answer that is not a list is an error" $C release-next
reset; pr "$SHA" CLOSED true release-next main "$URL/pull/28" pr; refused "pull request is closed" $C release-next
reset; pr "$SHA" MERGED true release-next main "$URL/pull/28" pr; refused "pull request is merged" $C release-next
reset; pr "$SHA" OPEN false release-next main "$URL/pull/28" pr; refused "pull request is ready for review, not a draft" $C release-next
reset; pr "$SHA" OPEN true other-branch main "$URL/pull/9" pr; refused "an unrelated draft, selected by number, is refused" $C 9
reset; pr "$SHA" OPEN true release-next develop "$URL/pull/28" pr; refused "pull request targets another branch" $C release-next
reset; pr "$SHA" OPEN true release-next main "https://github.com/other/repo/pull/3" pr; refused "pull request is in another repository" $C release-next
reset; pr nonsense OPEN true release-next main "$URL/pull/28" pr; refused "no commit in the pull request answer" $C release-next
reset; echo '{"behind_by":3}' > "$tmp/state/compare"; refused "main has commits the pull request lacks" $C release-next
reset; echo 'nonsense' > "$tmp/state/compare"; refused "the comparison with main is not understood" $C release-next
reset; pr "$SHA2" OPEN true release-next main "$URL/pull/28" pr2; refused "the pull request changed during the check" $C release-next
reset; pr "$SHA" CLOSED true release-next main "$URL/pull/28" pr2; refused "the pull request closed during the check" $C release-next
for sel in --web "-x" "https://github.com/other/repo/pull/1" "a b" "owner:branch"; do
  reset; out="$(run $C "$sel")"; rc=$?
  if [ $rc -ne 0 ] && [ -z "$out" ] && [ ! -s "$tmp/state/calls" ]; then ok "selector '$sel' is refused before any pull request is read"; else bad "selector '$sel' (exit $rc)"; fi; after_case
done

# Live version: the run that finished most recently decides.
runs() { printf '[%s]' "$1" > "$tmp/state/runs_completed"; }
r1="{\"status\":\"completed\",\"conclusion\":\"success\",\"headSha\":\"$SHA\",\"updatedAt\":\"2026-12-17T10:00:00Z\"}"
r2="{\"status\":\"completed\",\"conclusion\":\"success\",\"headSha\":\"$SHA2\",\"updatedAt\":\"2026-12-17T11:00:00Z\"}"
f2="{\"status\":\"completed\",\"conclusion\":\"failure\",\"headSha\":\"$SHA2\",\"updatedAt\":\"2026-12-17T11:00:00Z\"}"
reset; runs "$r1,$r2"; good "Live version prints the commit of the run that finished last" "$SHA2" $L
reset; runs "$r2,$r1"; good "the order of the answer does not matter" "$SHA2" $L
reset; runs "$r1,$f2"; refused "the last finished run failed: nothing is printed" $L
reset; runs "$r1,$f2"; run $L >/dev/null; grep -q "did not finish cleanly" "$tmp/err" && ok "the failure says what is not known" || bad "failure message"; after_case
reset; runs "{\"status\":\"completed\",\"conclusion\":\"cancelled\",\"headSha\":\"$SHA\",\"updatedAt\":\"2026-12-17T12:00:00Z\"}"; refused "a cancelled last run is not a clean deploy" $L
reset; runs ""; refused "no finished run" $L
reset; runs "{\"status\":\"completed\",\"conclusion\":\"success\",\"headSha\":\"short\",\"updatedAt\":\"2026-12-17T10:00:00Z\"}"; refused "a bad commit is refused" $L
reset; runs "$r2"; touch "$tmp/state/fail_runs"; refused "the runs cannot be read" $L

[ $fails -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
