#!/bin/sh
# Tests bin/upstream.sh with a stand-in for gh. Run from the repository
# root: sh tests/upstream.sh
# run passes its arguments on, and check calls it with some: SC2119/SC2120
# do not see through check.
# shellcheck disable=SC2119,SC2120
set -u
root=$(pwd)
work=$(mktemp -d) && [ -d "$work" ] || { echo "cannot make a temporary directory" >&2; exit 1; }
trap 'rm -rf "$work"' EXIT
failures=0
check() { # check DESCRIPTION COMMAND...
  desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "ok   $desc"; else echo "FAIL $desc"; failures=$((failures + 1)); fi
}

# The stand-in answers from files in $STUB and logs every call.
mkdir -p "$work/bin" "$work/stub"
cat >"$work/bin/gh" <<'EOF'
#!/bin/sh
echo "$*" >>"$STUB/log"
case "$1 $2" in
"api repos/"*)
  [ -f "$STUB/fail" ] && exit 1
  case "$*" in
  *'.commits[]'*) cat "$STUB/commits" ;;
  *'.files[]'*) cat "$STUB/files" ;;
  *) cat "$STUB/head" ;;
  esac ;;
"issue list") cat "$STUB/issues" 2>/dev/null || true ;;
"issue create" | "issue edit")
  while [ $# -gt 0 ]; do
    [ "$1" = --body-file ] && cp "$2" "$STUB/body"
    shift
  done ;;
esac
EOF
chmod +x "$work/bin/gh"
STUB=$work/stub
PATH=$work/bin:$PATH
export STUB PATH
sha=0123456789abcdef0123456789abcdef01234567
printf '# Upstream\n\nReviewed up to commit %s (a date).\n' "$sha" >"$work/record.md"
run() { (cd "$work" && sh "$root/bin/upstream.sh" --record record.md "$@") >"$work/out" 2>&1; }
reset() { rm -f "${STUB:?}"/*; }
ahead() { # ahead STATUS: two new commits, one of them hostile
  printf '%s 2 0 2 https://github.com/o/r/compare/x...main\n' "$1" >"$STUB/head"
  printf '%s\n' 'aaaaaaa 2026-12-23 Fix a thing' 'bbbbbbb 2026-12-24 Hi @someone ~~~ [x](https://e.example)' >"$STUB/commits"
  printf '%s\n' 'modified +3 -1 README.md' >"$STUB/files"
}

check "--help prints the purpose and the options" sh -c "sh '$root/bin/upstream.sh' --help | grep -q 'Lists what changed' && sh '$root/bin/upstream.sh' --help | grep -q -- '--issue'"
sh "$root/bin/upstream.sh" --bogus >/dev/null 2>&1
check "an unknown option exits 2" test $? = 2
printf '# Upstream\n' >"$work/empty.md"
check "a record without the line is an error" sh -c "! (cd '$work' && sh '$root/bin/upstream.sh' --record empty.md)"

reset; touch "$STUB/fail"
check "a failed comparison is an error" sh -c "! (cd '$work' && sh '$root/bin/upstream.sh' --record record.md)"

reset; ahead ahead
check "prints the new commits" run
check "  names them" grep -q 'aaaaaaa 2026-12-23 Fix a thing' "$work/out"
check "  opens no issue without --issue" sh -c "! grep -q '^issue' '$STUB/log'"
check "  compares from the reviewed commit" grep -q "compare/$sha...main" "$STUB/log"

reset; ahead ahead
check "opens an issue when there is none" run --issue
check "  with gh issue create" grep -q '^issue create --title Upstream changes in ArjanCodes/agent-baseline' "$STUB/log"
check "  upstream text stays inside the fence" sh -c "awk '/^~~~text/ { f = 1; next } /^~~~/ { f = 0 } /@someone/ && !f { bad = 1 } END { exit bad }' '$STUB/body'"
check "  a fence in a message cannot close it" sh -c "grep -q 'Hi @someone ~ ~ ~' '$STUB/body' && [ \$(grep -c '^~~~' '$STUB/body') = 4 ]"

reset; ahead ahead; echo 9 >"$STUB/issues"
check "updates the open issue" run --issue
check "  with gh issue edit" grep -q '^issue edit 9 --body-file' "$STUB/log"
check "  and opens no second one" sh -c "! grep -q '^issue create' '$STUB/log'"

reset; ahead diverged
run
check "warns when upstream no longer holds the reviewed commit" grep -q 'no longer holds the reviewed commit' "$work/out"

reset; printf 'identical 0 0 0 https://github.com/o/r/compare/x...main\n' >"$STUB/head"; echo 9 >"$STUB/issues"
check "closes the issue when nothing is left" run --issue
check "  with gh issue close" grep -q '^issue close 9' "$STUB/log"

reset; printf 'identical 0 0 0 https://github.com/o/r/compare/x...main\n' >"$STUB/head"
check "does nothing when nothing is new and no issue is open" run --issue
check "  no issue opened or closed" sh -c "! grep -qE '^issue (create|close|edit)' '$STUB/log'"

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "upstream tests passed"
