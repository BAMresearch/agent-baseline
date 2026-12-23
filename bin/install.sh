#!/bin/sh
# Installs or updates the shared agent skills in a repository.
#
#   sh bin/install.sh [--skills-only] TARGET
#
# Run it from a checkout of the baseline, at the release you want (a tag).
# It is safe to run again: it replaces only the shared skills it installed
# before, and creates the repository's own files only when they are
# missing. It never overwrites the repository's own files, except the
# marked block it keeps in AGENTS.md.
#
# Into TARGET it writes:
#   .agents/skills/<shared skill>/  copies, replaced on every run
#   .agents/skills/.baseline        where they came from, and which ones
#   with --skills-only, nothing else. Otherwise also, when missing:
#   .agents/skills/project/SKILL.md the repository's own skill (template)
#   .agents/settings.yml            which skills, from which release
#   .github/workflows/sync-skills.yml  the weekly sync (calls this repo's)
#   .claude/skills                  a link to ../.agents/skills
#   CLAUDE.md                       "@AGENTS.md"
#   AGENTS.md                       created, or the shared-skills block
#                                   added or refreshed between its markers
#
# Which skills: `use` and `ignore` under `skills:` in TARGET's
# .agents/settings.yml (`use: all` or a flow list such as
# `use: [guidelines, housekeeping]`); without the file, all of them.
set -eu

skills_only=no
if [ "${1:-}" = "--skills-only" ]; then skills_only=yes; shift; fi
[ $# -eq 1 ] || { echo "usage: sh bin/install.sh [--skills-only] TARGET" >&2; exit 2; }

here=$(cd "$(dirname "$0")/.." && pwd)
target=$(cd "$1" && pwd)
[ "$here" != "$target" ] || { echo "TARGET is the baseline itself." >&2; exit 2; }
src="$here/.agents/skills"
templates="$src/guidelines/templates"
settings="$target/.agents/settings.yml"
record="$target/.agents/skills/.baseline"

# Where these skills come from: the baseline's commit, and its tag if any.
sha=$(git -C "$here" rev-parse -q --verify HEAD 2>/dev/null || echo unknown)
ref=$(git -C "$here" describe --tags --exact-match 2>/dev/null || echo "$sha")
dirty=$(git -C "$here" status --porcelain -- .agents 2>/dev/null | head -n 1)
[ -z "$dirty" ] || echo "warning: the baseline's .agents/ has uncommitted changes; the record names $sha regardless."

# A value under `skills:` in the settings: a word, or a flow list, quoted
# or not. Prints "-" first when the key is present, so that an empty list
# can be told from a missing key.
setting() {
  [ -f "$settings" ] || return 0
  awk -v key="$1" '
    /^[^[:space:]#]/ { in_skills = ($0 ~ /^skills:/) }
    in_skills && $1 == key ":" {
      sub(/^[^:]*:[[:space:]]*/, ""); sub(/[[:space:]]*#.*$/, "")
      gsub(/[][,"'"'"']/, " "); print "-", $0; exit
    }' "$settings"
}

all=
for file in "$src"/*/SKILL.md; do
  skill=$(basename "$(dirname "$file")")
  [ "$skill" = project ] || all="$all $skill"
done
use=$(setting use)
case $use in
"") use=$all ;;
*) use=${use#-}; case " $use " in *" all "*) use=$all ;; esac ;;
esac
ignore=$(setting ignore); ignore=${ignore#-}

wanted=
for skill in $use; do
  case $skill in
  *[!a-z0-9-]* | -*) echo "'$skill' is not the name of a skill." >&2; exit 1 ;;
  project) echo "'project' is the repository's own skill, not a shared one." >&2; exit 1 ;;
  esac
  case " $ignore " in *" $skill "*) continue ;; esac
  [ -f "$src/$skill/SKILL.md" ] || { echo "The baseline has no skill named $skill." >&2; exit 1; }
  wanted="$wanted $skill"
done
case " $wanted " in
*" guidelines "*) ;;
*) echo "The guidelines skill is required: the other skills build on it. Check skills.use and skills.ignore in .agents/settings.yml." >&2; exit 1 ;;
esac

# A malformed shared-skills block in AGENTS.md stops everything before any
# change: exactly one start marker, then exactly one end marker, or none.
agents="$target/AGENTS.md"
if [ "$skills_only" = no ] && [ -f "$agents" ]; then
  markers=$(grep -E '^<!-- agent-baseline: (start|end)' "$agents" | sed -E 's/^<!-- agent-baseline: (start|end).*/\1/' | tr '\n' ' ')
  case $markers in
  "" | "start end ") ;;
  *) echo "AGENTS.md has a broken shared-skills block (markers: ${markers:-none}); repair it by hand, so that one start marker is followed by one end marker." >&2; exit 1 ;;
  esac
fi

# Shared skills: replace the ones installed before; never a skill of the
# repository's own that happens to share a name.
before=$(sed -n 2p "$record" 2>/dev/null || true)
mkdir -p "$target/.agents/skills"
for skill in $wanted; do
  if [ -e "$target/.agents/skills/$skill" ] || [ -L "$target/.agents/skills/$skill" ]; then
    case " $before " in
    *" $skill "*) ;;
    *) echo "$target has a skill of its own named $skill. Rename it, or list $skill under skills.ignore in .agents/settings.yml." >&2; exit 1 ;;
    esac
  fi
done
for skill in $before; do
  case " $wanted " in
  *" $skill "*) ;;
  *) case $skill in *[!a-z0-9-]* | -* | project) ;; *) rm -rf "${target:?}/.agents/skills/$skill"; echo "removed $skill" ;; esac ;;
  esac
done
for skill in $wanted; do
  rm -rf "${target:?}/.agents/skills/$skill"
  cp -R "$src/$skill" "$target/.agents/skills/$skill"
done
wanted=${wanted# }
printf '%s %s %s\n%s\n' "BAMresearch/agent-baseline" "$sha" "$ref" "$wanted" >"$record"
echo "shared skills from $ref:$wanted"

[ "$skills_only" = no ] || exit 0

# The repository's own files, only when missing.
create() { # create PATH: reads the content from stdin
  if [ -e "$target/$1" ] || [ -L "$target/$1" ]; then
    cat >/dev/null
    echo "kept $1"
  else
    mkdir -p "$(dirname "$target/$1")"
    cat >"$target/$1"
    echo "created $1"
  fi
}
name=$(basename "$target")
sed "s/PROJECT_NAME/$name/" "$templates/project.md" | create .agents/skills/project/SKILL.md
case $ref in
v[0-9]*) sed "s/^  ref: .*/  ref: $ref/" "$templates/settings.yml" ;;
*) cat "$templates/settings.yml" ;;
esac | create .agents/settings.yml
create .github/workflows/sync-skills.yml <"$templates/sync-caller.yml"
printf '@AGENTS.md\n' | create CLAUDE.md
if [ ! -e "$target/.claude/skills" ] && [ ! -L "$target/.claude/skills" ]; then
  mkdir -p "$target/.claude"
  ln -s ../.agents/skills "$target/.claude/skills"
  echo "created .claude/skills -> ../.agents/skills"
elif [ ! -L "$target/.claude/skills" ]; then
  echo "warning: .claude/skills is a directory, not a link to ../.agents/skills; Claude Code will not see the shared skills there."
fi
if [ -f "$target/CLAUDE.md" ] && ! grep -q '@AGENTS.md' "$target/CLAUDE.md"; then
  echo "warning: CLAUDE.md does not import AGENTS.md; add a line '@AGENTS.md'."
fi

# The marked block in AGENTS.md.
block="$templates/agents-block.md"
if [ ! -f "$agents" ]; then
  { printf '# Repository instructions\n\nThese instructions apply to human contributors and to coding agents. A more specific `AGENTS.md` in a subdirectory takes precedence for the files below it.\n\n'; cat "$block"; } >"$agents"
  echo "created AGENTS.md"
elif grep -q '^<!-- agent-baseline: start' "$agents"; then
  tmp=$(mktemp)
  awk -v block="$block" '
    /^<!-- agent-baseline: start/ { while ((getline line < block) > 0) print line; skip = 1; next }
    /^<!-- agent-baseline: end/ { skip = 0; next }
    !skip' "$agents" >"$tmp"
  if cmp -s "$tmp" "$agents"; then rm -f "$tmp"; echo "kept AGENTS.md"; else mv "$tmp" "$agents"; echo "refreshed the shared-skills block in AGENTS.md"; fi
else
  { printf '\n'; cat "$block"; } >>"$agents"
  echo "added the shared-skills block to AGENTS.md"
fi

cat <<EOF

Next, in $name:
- fill in .agents/skills/project/SKILL.md (commands, contracts, boundaries,
  hardware, knowledge, gotchas), and move this repository's own rules
  there from AGENTS.md; drop rules from AGENTS.md that the shared skills
  now state;
- check docs/current-state.md and docs/architecture.md (the documentation
  skill) and run .agents/skills/documentation/check-architecture.sh;
- commit on a branch, and open a pull request.
EOF
