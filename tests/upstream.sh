#!/bin/sh
# Tests bin/upstream.sh with a stand-in for gh (needs jq, as the script
# does). Run from the repository root: sh tests/upstream.sh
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
command -v jq >/dev/null 2>&1 || { echo "upstream tests need jq"; exit 1; }

# The stand-in answers from files in $STUB, fails a call when a file
# fail-<call> exists, and logs every call. Like gh, its issue close reads
# stdin.
mkdir -p "$work/bin" "$work/stub"
cat >"$work/bin/gh" <<'STUB'
#!/bin/sh
echo "$*" >>"$STUB/log"
case "$1 $2" in
"api repos/"*/commits/*) [ -f "$STUB/fail-head" ] && exit 1; cat "$STUB/head" ;;
"api repos/"*/compare/*) [ -f "$STUB/fail-compare" ] && exit 1; cat "$STUB/compare.json" ;;
"issue list") [ -f "$STUB/fail-list" ] && exit 1; cat "$STUB/issues.json" 2>/dev/null || echo '[]' ;;
"issue close") cat >/dev/null ;;
"issue create" | "issue edit")
  [ -f "$STUB/fail-edit" ] && exit 1
  while [ $# -gt 0 ]; do
    [ "$1" = --body-file ] && cp "$2" "$STUB/body"
    shift
  done ;;
esac
STUB
chmod +x "$work/bin/gh"
STUB=$work/stub
PATH=$work/bin:$PATH
export STUB PATH
sha=0123456789abcdef0123456789abcdef01234567
head=fedcba9876543210fedcba9876543210fedcba98
marker='<!-- bin/upstream.sh: ArjanCodes/agent-baseline -->'
printf '# Upstream\n\nReviewed up to commit %s (a date).\n' "$sha" >"$work/record.md"
run() { (cd "$work" && sh "$root/bin/upstream.sh" --record record.md "$@") >"$work/out" 2>&1; }
fails() { ! run "$@"; }
reset() { rm -f "${STUB:?}"/*; echo "$head" >"$STUB/head"; }
compare() { # compare STATUS AHEAD BEHIND [FILES]: two commits when ahead, one of them hostile
  jq -n --arg s "$1" --argjson a "$2" --argjson b "$3" --argjson nf "${4:-1}" '{
    status: $s, ahead_by: $a, behind_by: $b, total_commits: $a,
    commits: (if $a > 0 then [
      {sha: "aaaaaaa0", commit: {committer: {date: "2026-12-23T08:00:00Z"}, message: "Fix a thing\n\nThe body."}},
      {sha: "bbbbbbb0", commit: {committer: {date: "2026-12-24T08:00:00Z"}, message: "Hi @someone ~~~ [x](https://e.example)"}}
    ] else [] end),
    files: [range($nf) | {status: "modified", additions: 3, deletions: 1, filename: "dir/f\(.)\nx.md"}]
  }' >"$STUB/compare.json"
}
issues() { # issues [NUMBER[:nomarker]]...: the open issues with the label
  for i in "$@"; do
    case $i in
    *:nomarker) printf '{"number": %s, "body": "someone else"}\n' "${i%:*}" ;;
    *) jq -n --argjson n "$i" --arg m "$marker" '{number: $n, body: ($m + "\ntext")}' ;;
    esac
  done | jq -s . >"$STUB/issues.json"
}
logged() { grep -q -- "$1" "$STUB/log"; }
not_logged() { ! grep -q -- "$1" "$STUB/log"; }

check "--help prints the purpose and the options" sh -c "sh '$root/bin/upstream.sh' --help | grep -q 'Lists what changed' && sh '$root/bin/upstream.sh' --help | grep -q -- '--issue'"
sh "$root/bin/upstream.sh" --bogus >/dev/null 2>&1
check "an unknown option exits 2" test $? = 2
printf '# Upstream\n' >"$work/empty.md"
check "a record without the line is an error" sh -c "! (cd '$work' && sh '$root/bin/upstream.sh' --record empty.md)"

reset; touch "$STUB/fail-head"
check "a failure to read upstream's branch is an error" fails --issue
check "  and touches no issue" not_logged '^issue'
reset; touch "$STUB/fail-compare"
check "a failed comparison is an error" fails --issue
check "  and touches no issue" not_logged '^issue'

reset; compare ahead 2 0
check "prints the new commits" run
check "  names them" grep -q 'aaaaaaa 2026-12-23 Fix a thing' "$work/out"
check "  compares the reviewed commit with one fixed commit" logged "compare/$sha...$head"
check "  links that fixed comparison" grep -q "compare/$sha...$head" "$work/out"
check "  touches no issue without --issue" not_logged '^issue'
check "  gives the commands for all changes in a clone" grep -q "git diff --stat $sha $head" "$work/out"

reset; compare ahead 2 0
check "opens an issue when there is none" run --issue
check "  with the label" logged '^issue create --title Upstream changes in ArjanCodes/agent-baseline --label upstream'
check "  makes sure the label exists" logged '^label create upstream'
check "  marks the issue as its own" grep -qxF "$marker" "$STUB/body"
check "  upstream text stays inside the fence" sh -c "awk '/^~~~text/ { f = 1; next } /^~~~/ { f = 0 } /@someone|dir\\/f0/ && !f { bad = 1 } END { exit bad }' '$STUB/body'"
check "  a fence in a message cannot close it" sh -c "grep -q 'Hi @someone ~ ~ ~' '$STUB/body' && [ \$(grep -c '^~~~' '$STUB/body') = 6 ]"
check "  a file name with a line break stays on one line" grep -q 'modified +3 -1 dir/f0 x.md' "$STUB/body"

reset; compare ahead 2 0; issues 9
check "updates its open issue" run --issue
check "  with gh issue edit" logged '^issue edit 9 --body-file'
check "  and opens no second one" not_logged '^issue create'

reset; compare ahead 2 0; issues 9:nomarker
run --issue
check "leaves an issue without its marker alone" not_logged '^issue edit 9'
check "  and opens its own" logged '^issue create'

reset; compare ahead 2 0; issues 12 9
run --issue
check "with two of its issues open, updates the lower" logged '^issue edit 9 '
check "  and closes the other as a copy" logged '^issue close 12 '

reset; compare ahead 2 0; touch "$STUB/fail-list"
check "a failure to list the issues is an error" fails --issue
check "  and opens none" not_logged '^issue create'
reset; compare ahead 2 0; issues 9; touch "$STUB/fail-edit"
check "a failed update is an error" fails --issue

reset; compare diverged 2 3
run
check "warns when upstream no longer holds the reviewed commit" grep -q 'no longer holds the reviewed commit' "$work/out"

reset; compare ahead 2 0 300
run
check "says when the file list may be incomplete" grep -q 'at most 300 files' "$work/out"

reset; compare behind 0 2; issues 9
check "a rewound upstream is an error" fails --issue
check "  and closes nothing" not_logged '^issue close'

reset; compare identical 0 0; issues 9 12
check "closes its issues when nothing is left" run --issue
check "  every one of them" sh -c "grep -q '^issue close 9 ' '$STUB/log' && grep -q '^issue close 12 ' '$STUB/log'"

reset; compare identical 0 0; issues 9:nomarker
check "does nothing when nothing is new and none of its issues is open" run --issue
check "  no issue opened, edited or closed" not_logged '^issue \(create\|close\|edit\)'

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "upstream tests passed"
