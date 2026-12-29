#!/bin/sh
# Checks the baseline itself. Run from the repository root: sh bin/check.sh
# - every skill has a SKILL.md whose name matches its folder and whose
#   description is present and at most 1024 characters (Agent Skills),
#   and whose frontmatter parses as YAML (also the project-skill template);
# - every ".agents/skills/..." path the skills and README name exists here
#   (paths in a repository's own `project` skill, and upstream paths
#   followed by "at commit", excepted);
# - every "the `NAME` skill" names a skill that exists (or `project`);
# - no line in the skills ends in blanks: a repository's whitespace hook
#   would rewrite the installed copies, and the next sync would undo it;
# - the shell scripts parse (and pass shellcheck, when installed);
# - the architecture document matches the repository;
# - the tests of the installer, the architecture check and the upstream
#   check pass.
set -u
status=0
fail() { echo "$*"; status=1; }

skills=
for dir in .agents/skills/*/; do
  skill=$(basename "$dir")
  skills="$skills $skill"
  file="$dir/SKILL.md"
  [ -f "$file" ] || { fail "$skill: no SKILL.md"; continue; }
  [ "$(sed -n 1p "$file")" = "---" ] || fail "$file: no frontmatter"
  name=$(awk 'NR > 1 && /^---$/ { exit } /^name:/ { sub(/^name:[[:space:]]*/, ""); print }' "$file")
  [ "$name" = "$skill" ] || fail "$file: name '$name' is not the folder name '$skill'"
  printf '%s' "$name" | grep -qE '^[a-z0-9]([a-z0-9-]{0,62}[a-z0-9])?$' || fail "$file: '$name' is not a valid skill name"
  desc=$(awk 'NR > 1 && /^---$/ { exit } /^description:/ { sub(/^description:[[:space:]]*/, ""); print }' "$file")
  [ -n "$desc" ] || fail "$file: no description"
  [ "${#desc}" -le 1024 ] || fail "$file: description longer than 1024 characters (${#desc})"
done

# The frontmatter must parse as YAML (needs PyYAML, or uv to fetch it).
frontmatter="tests/frontmatter.py .agents/skills/*/SKILL.md .agents/skills/guidelines/templates/project.md"
if python3 -I -c 'import yaml' 2>/dev/null; then
  # shellcheck disable=SC2086
  python3 -I $frontmatter || status=1
elif command -v uv >/dev/null 2>&1; then
  # shellcheck disable=SC2086
  uv run -q --no-project --with pyyaml python -I $frontmatter || status=1
else
  echo "no PyYAML and no uv: frontmatter not parsed"
fi

docs=$(git ls-files '.agents/skills' 'README.md' 'AGENTS.md' 'docs' | grep -E '\.(md|sh|yml)$')
# (A path followed by "at commit" names a file in ArjanCodes/agent-baseline.)
# shellcheck disable=SC2086
for path in $(grep -ohE '\.agents/skills/[A-Za-z0-9_./-]*[A-Za-z0-9_]( at commit)?' $docs | grep -v ' at commit$' | sort -u); do
  case $path in
  .agents/skills/project/* | .agents/skills/.baseline) continue ;;
  esac
  [ -e "$path" ] || fail "missing path: $path"
done
# shellcheck disable=SC2086
for name in $(grep -ohE 'the `[a-z0-9-]+` skill' $docs | sed -E 's/the `([a-z0-9-]+)` skill/\1/' | sort -u); do
  case " $skills project " in *" $name "*) ;; *) fail "unknown skill: $name" ;; esac
done

# shellcheck disable=SC2046
blanks=$(grep -nE '[[:blank:]]+$' $(git ls-files '.agents/skills') /dev/null)
[ -z "$blanks" ] || fail "lines ending in blanks (a whitespace hook would rewrite them):
$blanks"

for script in $(git ls-files '*.sh'); do
  sh -n "$script" || fail "$script does not parse"
done
if command -v shellcheck >/dev/null 2>&1; then
  # shellcheck disable=SC2046
  shellcheck -s sh $(git ls-files '*.sh') || status=1
elif command -v uvx >/dev/null 2>&1; then
  # shellcheck disable=SC2046
  uvx -q --from shellcheck-py shellcheck -s sh $(git ls-files '*.sh') || status=1
else
  echo "no shellcheck: skipped"
fi

sh .agents/skills/documentation/check-architecture.sh || status=1
sh tests/install.sh || status=1
sh tests/architecture.sh || status=1
sh tests/upstream.sh || status=1
sh tests/tag-release.sh || status=1
sh tests/github-release.sh || status=1

[ "$status" = 0 ] && echo "all checks passed"
exit "$status"
