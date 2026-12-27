#!/bin/sh
# Tests bin/github-release.sh with a stand-in for gh. Run from the
# repository root: sh tests/github-release.sh
set -u
root=$(pwd)
work=$(mktemp -d) && [ -d "$work" ] || { echo "cannot make a temporary directory" >&2; exit 1; }
trap 'rm -rf "$work"' EXIT
failures=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; failures=$((failures + 1)); }

# The stand-in: `release view` succeeds when $work/released exists;
# `release create` logs its arguments and the notes, and fails when
# $work/fail-create exists.
mkdir -p "$work/bin" "$work/repo"
cat >"$work/bin/gh" <<'GH'
#!/bin/sh
case "$1 $2" in
"release view") [ -f "$STUB/released" ] ;;
"release create")
  [ -f "$STUB/fail-create" ] && exit 1
  echo "$*" >>"$STUB/log"
  while [ $# -gt 0 ]; do [ "$1" = --notes-file ] && cat "$2" >>"$STUB/log"; shift; done
  ;;
*) exit 1 ;;
esac
GH
chmod +x "$work/bin/gh"
STUB=$work PATH="$work/bin:$PATH"
export STUB PATH

cd "$work/repo" || exit 1
printf '[project]\nname = "x"\nversion = "0.3.1"\n' >pyproject.toml
cat >CHANGELOG.md <<'MD'
# CHANGELOG

<!-- version list -->

## v0.3.1 (2026-12-27)

### Bug Fixes

- The fix.

## v0.3.0 (2026-12-27)

- Older.
MD

# run ARGS...: the script here; its output in $work/out, exit in $got.
run() { sh "$root/bin/github-release.sh" "$@" >"$work/out" 2>&1; got=$?; }
expect() { if [ "$got" = "$2" ]; then pass "$1"; else fail "$1 (exit $got)"; sed 's/^/     /' "$work/out"; fi; }

run --help; expect "help" 0
run; expect "no tag" 2
run v0.3.1 v0.3.0; expect "two tags" 2
run --bogus v0.3.1; expect "a wrong option" 2
run v0.3.0; expect "a tag that does not match pyproject.toml" 1

run --notes v0.3.1; expect "notes" 0
if grep -q "The fix" "$work/out" && ! grep -q "Older" "$work/out"; then pass "the notes are this version's section"; else fail "the notes are this version's section"; fi

run v0.3.1; expect "creates the release" 0
if grep -q "^release create v0.3.1 --verify-tag" "$work/log" && grep -q "The fix" "$work/log"; then pass "with its tag and notes"; else fail "with its tag and notes"; fi

: >"$work/log" && touch "$work/released"
run v0.3.1; expect "a release that exists" 0
if [ ! -s "$work/log" ]; then pass "is not created again"; else fail "is not created again"; fi

rm "$work/released" && touch "$work/fail-create"
run v0.3.1; expect "a failed create" 1

rm CHANGELOG.md "$work/fail-create"
run --notes v0.3.1; expect "no changelog" 0
if grep -q "See CHANGELOG.md" "$work/out"; then pass "points to the changelog"; else fail "points to the changelog"; fi

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "github-release tests passed"
