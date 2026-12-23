#!/bin/sh
# Tests bin/install.sh in throwaway repositories. Run from the repository
# root: sh tests/install.sh
set -u
root=$(pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0
check() { # check DESCRIPTION COMMAND...
  desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "ok   $desc"; else echo "FAIL $desc"; failures=$((failures + 1)); fi
}
install() { sh "$root/bin/install.sh" "$@" >"$work/log" 2>&1; }
new_repo() { rm -rf "$work/t"; mkdir "$work/t"; git -C "$work/t" init -q; }
all=$(for f in "$root"/.agents/skills/*/SKILL.md; do basename "$(dirname "$f")"; done | tr '\n' ' ' | sed 's/ $//')

# A fresh repository gets everything.
new_repo
check "installs into an empty repository" install "$work/t"
for skill in $all; do check "copies $skill" test -f "$work/t/.agents/skills/$skill/SKILL.md"; done
check "records the skills" grep -qx "$all" "$work/t/.agents/skills/.baseline"
check "creates the project skill" grep -q '^# t$' "$work/t/.agents/skills/project/SKILL.md"
check "creates the settings" test -f "$work/t/.agents/settings.yml"
check "creates the sync workflow" test -f "$work/t/.github/workflows/sync-skills.yml"
check "links .claude/skills" test "$(readlink "$work/t/.claude/skills")" = ../.agents/skills
check "creates CLAUDE.md" grep -qx '@AGENTS.md' "$work/t/CLAUDE.md"
check "creates AGENTS.md with the block" grep -q '^<!-- agent-baseline: start' "$work/t/AGENTS.md"

# Running again changes nothing.
(cd "$work/t" && git add -A && git -c user.name=t -c user.email=t@t commit -qm init)
check "runs again" install "$work/t"
check "changes nothing the second time" test -z "$(git -C "$work/t" status --porcelain)"

# The repository's own files are kept; the block is refreshed in place.
echo "own text" >>"$work/t/.agents/skills/project/SKILL.md"
sed 's/Shared skills/Old heading/' "$work/t/AGENTS.md" >"$work/AGENTS" && mv "$work/AGENTS" "$work/t/AGENTS.md"
echo "after the block" >>"$work/t/AGENTS.md"
install "$work/t"
check "keeps the project skill" grep -q '^own text$' "$work/t/.agents/skills/project/SKILL.md"
check "refreshes the block" grep -q '^## Shared skills' "$work/t/AGENTS.md"
check "drops the old block" sh -c "! grep -q 'Old heading' '$work/t/AGENTS.md'"
check "keeps text after the block" grep -q '^after the block$' "$work/t/AGENTS.md"
check "keeps one block" test "$(grep -c '^<!-- agent-baseline: start' "$work/t/AGENTS.md")" = 1

# A shared skill is replaced, including files it no longer has.
echo stray >"$work/t/.agents/skills/guidelines/stray.md"
install "$work/t"
check "removes a stray file in a shared skill" test ! -e "$work/t/.agents/skills/guidelines/stray.md"

# use and ignore in the settings.
printf 'skills:\n  baseline: BAMresearch/agent-baseline\n  ref: v0.1.0\n  use: [guidelines, housekeeping, release]\n  ignore: [release]\n' >"$work/t/.agents/settings.yml"
check "installs with use and ignore" install --skills-only "$work/t"
check "takes guidelines" test -d "$work/t/.agents/skills/guidelines"
check "leaves out an ignored skill" test ! -e "$work/t/.agents/skills/release"
check "removes a skill no longer used" test ! -e "$work/t/.agents/skills/bsb"
check "keeps the project skill when syncing" test -f "$work/t/.agents/skills/project/SKILL.md"

# Refusals.
new_repo
mkdir -p "$work/t/.agents/skills/housekeeping"
echo mine >"$work/t/.agents/skills/housekeeping/SKILL.md"
check "refuses to overwrite a skill of the repository's own" sh -c "! sh '$root/bin/install.sh' '$work/t'"
check "leaves that skill alone" grep -qx mine "$work/t/.agents/skills/housekeeping/SKILL.md"
new_repo
printf 'skills:\n  use: [nosuchskill]\n' >"$work/settings.yml"
mkdir -p "$work/t/.agents" && cp "$work/settings.yml" "$work/t/.agents/settings.yml"
check "refuses an unknown skill" sh -c "! sh '$root/bin/install.sh' '$work/t'"
printf 'skills:\n  use: [project]\n' >"$work/t/.agents/settings.yml"
check "refuses project as a shared skill" sh -c "! sh '$root/bin/install.sh' '$work/t'"
new_repo
printf '# Mine\n\nMy rules.\n' >"$work/t/AGENTS.md"
install "$work/t"
check "appends the block to an existing AGENTS.md" grep -q '^My rules.$' "$work/t/AGENTS.md"
check "and adds the block" grep -q '^<!-- agent-baseline: end' "$work/t/AGENTS.md"

if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "install tests passed"
