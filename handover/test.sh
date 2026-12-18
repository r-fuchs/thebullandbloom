#!/usr/bin/env bash
# Tests the Handover check and Live version commands written on the sheet, against stand-ins only.
# Nothing here uses the caller's gh, git settings or home: the commands run with a clean
# environment, a throwaway home, and fake gh, git, curl and wrangler first (and only) on the path.
# The fakes only answer from files; git, curl and wrangler record a call and fail.
set -u
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home" "$tmp/state"
pydir="$(dirname "$(command -v python3)")"

cat > "$tmp/bin/gh" <<'FAKE'
#!/usr/bin/env bash
# fake gh: checks what it is asked, answers from $S files, changes nothing
S="$FAKE_STATE"
echo "$*" >> "$S/calls"
case "$1 $2" in
  "repo view")
    cat "$S/repo_url";;
  "pr view")
    # the selector must come after "--"
    case " $* " in *" -- "*) ;; *) echo "fake gh: pr view without --" >&2; exit 98;; esac
    n=$(( $(cat "$S/pr_reads" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$S/pr_reads"
    if [ "$n" -ge 2 ] && [ -f "$S/pr2" ]; then cat "$S/pr2"; else cat "$S/pr"; fi;;
  "run list")
    wf=""; st=""; prev=""
    for a in "$@"; do
      [ "$prev" = "--workflow" ] && wf="$a"
      [ "$prev" = "--status" ] && st="$a"
      prev="$a"
    done
    [ "$wf" = "Deploy" ] || { echo "fake gh: wrong workflow '$wf'" >&2; exit 97; }
    case "$st" in
      queued|in_progress|waiting|requested|pending|success) ;;
      *) echo "fake gh: unexpected status '$st'" >&2; exit 96;;
    esac
    [ -f "$S/fail_runs" ] && exit 1
    if [ -f "$S/runs_$st" ]; then cat "$S/runs_$st"; else echo "[]"; fi;;
  *) echo "fake gh: unexpected call: $*" >&2; exit 99;;
esac
FAKE
for t in git curl wrangler; do
  printf '#!/usr/bin/env bash\necho "%s $*" >> "$FAKE_STATE/forbidden"\nexit 99\n' "$t" > "$tmp/bin/$t"
done
chmod +x "$tmp/bin/"*

SHA=0123456789abcdef0123456789abcdef01234567
SHA2=fedcba9876543210fedcba9876543210fedcba98
URL=https://github.com/example/shop
fails=0
reset() { rm -rf "$tmp/state"; mkdir -p "$tmp/state"; echo "$URL" > "$tmp/state/repo_url"
          pr "$SHA" OPEN main "$URL/pull/28" pr; }
pr() { printf '{"state":"%s","headRefOid":"%s","baseRefName":"%s","url":"%s"}\n' "$2" "$1" "$3" "$4" > "$tmp/state/$5"; }
sheet_cmd() { # the backticked command on the sheet's line for $1, or nothing
  grep -m1 "^$1:" "$root/AGENTS.md" | sed -n 's/^[^`]*`\([^`]*\)`.*/\1/p'; }
run() { # run a command line the way the sheet runs it, in the project folder, in a clean world
  ( cd "$root" && env -i PATH="$tmp/bin:$pydir:/usr/bin:/bin" HOME="$tmp/home" FAKE_STATE="$tmp/state" \
      GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null bash -c "$1" 2>"$tmp/err" ); }
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fails=$((fails+1)); }
good() { # name, expected output, command
  local out rc; out="$(run "$3")"; rc=$?
  { [ $rc -eq 0 ] && [ "$out" = "$2" ]; } && ok "$1" || bad "$1 (exit $rc, output '$out')"; }
refused() { # name, command
  local out rc; out="$(run "$2")"; rc=$?
  { [ $rc -ne 0 ] && [ -z "$out" ]; } && ok "$1" || bad "$1 (exit $rc, output '$out')"; }

check="$(sheet_cmd "Handover check")"; live="$(sheet_cmd "Live version")"
[ -n "$check" ] && ok "the sheet has a Handover check command" || bad "no Handover check command on the sheet"
[ -n "$live" ] && ok "the sheet has a Live version command" || bad "no Live version command on the sheet"

reset; good "open pull request into main, nothing running: prints the commit" "$SHA" "$check"
reset; echo "[{\"status\":\"in_progress\",\"databaseId\":1}]" > "$tmp/state/runs_in_progress"
refused "a Deploy run is running" "$check"
for st in queued waiting requested pending; do
  reset; echo "[{\"status\":\"$st\",\"databaseId\":1}]" > "$tmp/state/runs_$st"
  refused "an old Deploy run that is $st is found" "$check"
done
reset; echo '[{"status":"completed","databaseId":1}]' > "$tmp/state/runs_queued"
good "a finished run in the answer is filtered out" "$SHA" "$check"
reset; touch "$tmp/state/fail_runs"; refused "Deploy runs cannot be read" "$check"
reset; echo "not json" > "$tmp/state/runs_queued"; refused "a malformed Deploy answer is an error" "$check"
reset; echo "" > "$tmp/state/runs_queued"; refused "an empty Deploy answer is an error" "$check"
reset; echo '{"a":1}' > "$tmp/state/runs_queued"; refused "an answer that is not a list is an error" "$check"
reset; pr "$SHA" CLOSED main "$URL/pull/28" pr; refused "pull request is closed" "$check"
reset; pr "$SHA" MERGED main "$URL/pull/28" pr; refused "pull request is merged" "$check"
reset; pr "$SHA" OPEN develop "$URL/pull/28" pr; refused "pull request targets another branch" "$check"
reset; pr "$SHA" OPEN main "https://github.com/other/repo/pull/3" pr; refused "pull request is in another repository" "$check"
reset; pr nonsense OPEN main "$URL/pull/28" pr; refused "no commit in the pull request answer" "$check"
reset; pr "$SHA" OPEN main "$URL/pull/28" pr; pr "$SHA2" OPEN main "$URL/pull/28" pr2
refused "the pull request changed during the check" "$check"
reset; pr "$SHA" OPEN main "$URL/pull/28" pr; pr "$SHA" CLOSED main "$URL/pull/28" pr2
refused "the pull request closed during the check" "$check"
for bad_sel in --web "-x" "https://github.com/other/repo/pull/1" "a b" "owner:branch"; do
  reset; out="$(cd "$root" && env -i PATH="$tmp/bin:$pydir:/usr/bin:/bin" HOME="$tmp/home" FAKE_STATE="$tmp/state" \
        bash -c './handover/check.sh "$0"' "$bad_sel" 2>/dev/null)"; rc=$?
  if [ $rc -ne 0 ] && [ -z "$out" ] && ! grep -q "^pr view" "$tmp/state/calls" 2>/dev/null; then
    ok "selector '$bad_sel' is refused before any pull request is read"; else bad "selector '$bad_sel' (exit $rc)"; fi
done
reset; out="$(cd "$root" && env -i PATH="$tmp/bin:$pydir:/usr/bin:/bin" HOME="$tmp/home" FAKE_STATE="$tmp/state" \
      ./handover/check.sh 28 2>/dev/null)"; [ "$out" = "$SHA" ] && ok "a pull request number is accepted" || bad "number selector"

reset; echo "[{\"headSha\":\"$SHA2\"}]" > "$tmp/state/runs_success"
good "Live version prints the commit of the last successful Deploy run" "$SHA2" "$live"
reset; refused "Live version prints nothing when there is no successful run" "$live"
reset; echo '[{"headSha":"short"}]' > "$tmp/state/runs_success"; refused "Live version refuses a bad commit" "$live"
reset; echo "[{\"headSha\":\"$SHA2\"}]" > "$tmp/state/runs_success"; touch "$tmp/state/fail_runs"
refused "Live version fails when the runs cannot be read" "$live"

[ -f "$tmp/state/forbidden" ] && bad "git, curl or wrangler was called: $(cat "$tmp/state/forbidden")" || ok "no git, curl or wrangler call"
[ $fails -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
