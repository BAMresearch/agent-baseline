#!/bin/sh
# Tests .agents/skills/documentation/check-architecture.sh in a throwaway
# repository. Run from the repository root: sh tests/architecture.sh
set -u
root=$(pwd)
work=$(mktemp -d) && [ -d "$work" ] || { echo "cannot make a temporary directory" >&2; exit 1; }
trap 'rm -rf "$work"' EXIT
failures=0
cd "$work" && git init -q && mkdir -p old/src src/pkg/adapter docs
touch old/src/io.py.bak src/pkg/adapter/app.py src/pkg/views.py
echo "views_table = 1" >src/pkg/views.py
git add -A && git -c user.name=t -c user.email=t@t commit -qm init
commit=$(git rev-parse --short HEAD)
check() { # check DESCRIPTION EXPECTED-EXIT NAME...
  desc=$1 want=$2; shift 2
  { printf '# A\n\nDescribes commit %s.\n\n' "$commit"; for n in "$@"; do printf -- '- `%s`\n' "$n"; done; } >docs/architecture.md
  sh "$root/.agents/skills/documentation/check-architecture.sh" >/dev/null 2>&1
  got=$?
  if [ "$got" = "$want" ]; then echo "ok   $desc"; else echo "FAIL $desc (exit $got)"; failures=$((failures + 1)); fi
}
check "a full path" 0 src/pkg/adapter/app.py
check "a path from a folder boundary" 0 adapter/app.py
check "a folder" 0 src/pkg/
check "a glob" 0 'src/pkg/*.py'
check "a file name" 0 app.py
check "a word in the files" 0 views_table
check "not a partial path" 1 src/pk
check "not a path with a different ending" 1 src/io.py
check "not a path that only starts a segment" 1 dapter/app.py
check "not an unknown name" 1 nosuchthing
printf '# A\n\n- `app.py`\n' >docs/architecture.md
sh "$root/.agents/skills/documentation/check-architecture.sh" >/dev/null 2>&1 && { echo "FAIL a document without its commit"; failures=$((failures + 1)); } || echo "ok   a document without its commit"
if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "architecture check tests passed"
