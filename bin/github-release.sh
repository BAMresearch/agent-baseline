#!/bin/sh
# Creates the GitHub release of a release tag, with that version's section
# of CHANGELOG.md as its notes, unless the release exists already. Run by
# CI (.github/workflows/ci.yml) in a checkout of the tagged commit.
#
# Usage: sh bin/github-release.sh [--notes] TAG
#   TAG         the tag, vX.Y.Z; it must name the version in pyproject.toml
#   --notes     print the notes only, and create nothing
#   -h, --help  this text
#
# Needs python3 (3.11 or newer, for tomllib), and gh with GH_TOKEN and
# GH_REPO, or logged in, in a checkout of the repository.
# Exits 0 when the release exists or was created, or the notes were
# printed; 1 on an error; 2 on wrong usage.
set -eu
notes_only=no
tag=

usage() { awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"; }
die() { echo "github-release.sh: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case $1 in
  --notes) notes_only=yes ;;
  -h | --help) usage; exit 0 ;;
  -*) echo "github-release.sh: unknown option $1 (see --help)" >&2; exit 2 ;;
  *)
    [ -z "$tag" ] || { echo "github-release.sh: one tag only (see --help)" >&2; exit 2; }
    tag=$1
    ;;
  esac
  shift
done
[ -n "$tag" ] || { echo "github-release.sh: no tag given (see --help)" >&2; exit 2; }

[ -f pyproject.toml ] || die "no pyproject.toml here"
version=$(python3 -c 'import sys, tomllib; print(tomllib.load(sys.stdin.buffer)["project"]["version"])' <pyproject.toml) ||
  die "no version in pyproject.toml"
[ "$tag" = "v$version" ] || die "$tag does not match the version here, $version"

work=$(mktemp -d) && [ -d "$work" ] || die "cannot make a temporary directory"
trap 'rm -rf "$work"' EXIT
python3 - "$version" >"$work/notes.md" <<'PY' || die "cannot read the notes from CHANGELOG.md"
import re, sys
try:
    text = open("CHANGELOG.md").read()
except FileNotFoundError:
    text = ""
section = re.search(rf"^## v{re.escape(sys.argv[1])}\b.*?$(.*?)(?=^## v|\Z)", text, re.M | re.S)
print(section.group(1).strip() if section else "See CHANGELOG.md.")
PY

if [ "$notes_only" = yes ]; then
  cat "$work/notes.md"
  exit 0
fi
command -v gh >/dev/null 2>&1 || die "needs gh"
if gh release view "$tag" >/dev/null 2>&1; then
  echo "$tag is released already."
  exit 0
fi
if ! gh release create "$tag" --verify-tag --title "$tag" --notes-file "$work/notes.md"; then
  # Another run may have created it meanwhile.
  gh release view "$tag" >/dev/null 2>&1 || die "cannot create the release $tag"
  echo "$tag is released already."
fi
