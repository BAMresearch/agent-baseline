#!/bin/sh
# Tests bin/tag-release.sh against a throwaway remote. Run from the
# repository root: sh tests/tag-release.sh
set -u
root=$(pwd)
work=$(mktemp -d) && [ -d "$work" ] || { echo "cannot make a temporary directory" >&2; exit 1; }
trap 'rm -rf "$work"' EXIT
failures=0
pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; failures=$((failures + 1)); }
GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL

# run ARGS...: the script in the clone; its output in $work/out, exit in $got.
run() { (cd "$work/clone" && sh "$root/bin/tag-release.sh" "$@") >"$work/out" 2>&1; got=$?; }
expect() { # expect DESCRIPTION EXIT
  if [ "$got" = "$2" ]; then pass "$1"; else fail "$1 (exit $got)"; sed 's/^/     /' "$work/out"; fi
}
remote_tag() { git -C "$work/origin.git" rev-parse --verify -q "refs/tags/$1^{commit}"; }
setversion() { printf '[project]\nname = "x"\nversion = "%s"\n' "$1" >pyproject.toml; git add pyproject.toml; }

git init -q --bare -b main "$work/origin.git"
git clone -q "$work/origin.git" "$work/clone" 2>/dev/null
cd "$work/clone" || exit 1
git switch -q -c main
setversion 0.2.0 && git commit -qm "chore(release): v0.2.0"
git tag -a v0.2.0 -m v0.2.0
echo a >a && git add a && git commit -qm "feat: a"
# The release pull request, merged like on GitHub.
git switch -q -c release/next && setversion 0.3.0 && git commit -qm "chore(release): v0.3.0"
git switch -q main && git merge -q --no-ff -m "Merge pull request #10 from release/next" release/next
release=$(git rev-parse HEAD)
echo b >b && git add b && git commit -qm "fix: b"
git push -q origin main v0.2.0
cd "$root" || exit 1

run --help; expect "help" 0
if grep -q 'Usage: sh bin/tag-release.sh' "$work/out"; then pass "help shows the usage"; else fail "help shows the usage"; fi
run --bogus; expect "a wrong option" 2
run --remote; expect "--remote without a name" 2
run --remote nosuch; expect "an unknown remote" 1

run --dry-run; expect "dry run" 0
if grep -q "Would tag $(printf '%.7s' "$release")" "$work/out"; then pass "dry run names the merge that set the version"; else fail "dry run names the merge that set the version"; fi
if [ -z "$(remote_tag v0.3.0)" ] && ! git -C "$work/clone" rev-parse -q --verify refs/tags/v0.3.0 >/dev/null; then pass "dry run tags nothing"; else fail "dry run tags nothing"; fi

run; expect "tags" 0
if [ "$(remote_tag v0.3.0)" = "$release" ]; then pass "the tag on the remote is on the release merge, not on main's head"; else fail "the tag on the remote is on the release merge, not on main's head"; fi
if [ "$(git -C "$work/origin.git" cat-file -t refs/tags/v0.3.0)" = tag ]; then pass "the tag is annotated"; else fail "the tag is annotated"; fi

run; expect "a second run" 0
if grep -q "nothing to do" "$work/out"; then pass "a second run does nothing"; else fail "a second run does nothing"; fi

# A tag of that name on another commit.
git -C "$work/clone" push -q origin :refs/tags/v0.3.0
git -C "$work/clone" tag -d v0.3.0 >/dev/null
git -C "$work/clone" tag -a v0.3.0 -m v0.3.0 HEAD~2
git -C "$work/clone" push -q origin v0.3.0
run; expect "a tag on another commit on the remote" 1
git -C "$work/clone" push -q origin :refs/tags/v0.3.0
run; expect "a local tag on another commit" 1
if [ -z "$(remote_tag v0.3.0)" ]; then pass "nothing is pushed then"; else fail "nothing is pushed then"; fi
git -C "$work/clone" tag -d v0.3.0 >/dev/null

# A lightweight tag on the right commit counts as done.
git -C "$work/clone" tag v0.3.0 "$release"
git -C "$work/clone" push -q origin v0.3.0
run; expect "a lightweight tag on the release merge" 0
if grep -q "nothing to do" "$work/out"; then pass "it is left as it is"; else fail "it is left as it is"; fi
git -C "$work/clone" push -q origin :refs/tags/v0.3.0
git -C "$work/clone" tag -d v0.3.0 >/dev/null

# A shallow clone cannot tell which commit set the version.
git clone -q --depth 1 "file://$work/origin.git" "$work/shallow" 2>/dev/null
(cd "$work/shallow" && sh "$root/bin/tag-release.sh" --dry-run) >"$work/out" 2>&1; got=$?
expect "a shallow clone" 1
if [ -z "$(remote_tag v0.3.0)" ]; then pass "nothing is tagged from it"; else fail "nothing is tagged from it"; fi

# Version 0.0.0.
(cd "$work/clone" && setversion 0.0.0 && git commit -qm "chore: reset" && git push -q origin main)
run; expect "version 0.0.0" 1

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "tag-release tests passed"
