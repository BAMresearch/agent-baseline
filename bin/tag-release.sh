#!/bin/sh
# Tags the release that a merged release pull request prepared, and pushes
# the tag, for when CI could not: its tag job normally tags the merge of
# "chore(release): vX.Y.Z" itself, and says so when GitHub refuses it.
# Pushing the tag makes CI create the GitHub release.
#
# Usage: sh bin/tag-release.sh [--dry-run] [--remote NAME]
#   (no option)   fetch, find the commit on the remote's main that set the
#                 version in pyproject.toml, tag it vVERSION (annotated)
#                 and push the tag
#   --dry-run     say what it would tag; it still fetches, but creates and
#                 pushes no tag
#   --remote NAME the remote to fetch from and push to (default: origin)
#   -h, --help    this text
#
# GitHub refused v0.3.0's tag from CI's workflow token, which can never
# get the "workflows" permission the refusal asked for (docs/decisions.md,
# 2026-12-27); a tag pushed with the maintainer's own login went through.
# Needs git and python3 (3.11 or newer, for tomllib), in a full clone: a
# shallow one cannot tell which commit set the version.
# Exits 0 when it tagged, would have (--dry-run), or found the tag already
# there on the same commit; 1 on an error, including a tag of that name
# on another commit; 2 on a wrong option.
set -eu
remote=origin
dry=no

usage() { awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$0"; }
die() { echo "tag-release.sh: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case $1 in
  --dry-run) dry=yes ;;
  --remote)
    [ $# -ge 2 ] || { echo "tag-release.sh: --remote needs a name" >&2; exit 2; }
    remote=$2
    shift
    ;;
  -h | --help) usage; exit 0 ;;
  *) echo "tag-release.sh: unknown option $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done

git rev-parse --git-dir >/dev/null 2>&1 || die "not in a git repository"
[ "$(git rev-parse --is-shallow-repository)" = false ] || die "a shallow clone: run git fetch --unshallow first"
git fetch -q --tags "$remote" || die "cannot fetch the tags of $remote"
git fetch -q "$remote" main || die "cannot fetch main from $remote"
main=$(git rev-parse --verify -q 'FETCH_HEAD^{commit}') || die "no main on $remote"

# The version in pyproject.toml at a commit; empty when there is none.
version_at() {
  git show "$1:pyproject.toml" 2>/dev/null |
    python3 -c 'import sys, tomllib; print(tomllib.load(sys.stdin.buffer)["project"]["version"])' 2>/dev/null || true
}

version=$(version_at "$main")
[ -n "$version" ] || die "no version in pyproject.toml on $remote/main"
[ "$version" != "0.0.0" ] || die "version 0.0.0: nothing to tag"
tag="v$version"

# The newest commit along main's first parents whose parent had another
# version: the merge of the release pull request.
commit=
for c in $(git rev-list --first-parent "$main" -- pyproject.toml); do
  if [ "$(version_at "$c^1")" != "$version" ]; then commit=$c; break; fi
done
[ -n "$commit" ] || die "no commit on $remote/main sets version $version"
what="$(git log -1 --format='%h %s' "$commit")"

remote_tag=$(git ls-remote --tags "$remote" "refs/tags/$tag^{}" | awk '{ print $1 }')
[ -n "$remote_tag" ] || remote_tag=$(git ls-remote --tags "$remote" "refs/tags/$tag" | awk '{ print $1 }')
if [ -n "$remote_tag" ]; then
  [ "$remote_tag" = "$commit" ] || die "$tag is on $remote already, on $(git rev-parse --short "$remote_tag" 2>/dev/null || echo "$remote_tag"), not on $what"
  echo "$tag is on $remote already, on $what: nothing to do."
  exit 0
fi
if local_tag=$(git rev-parse --verify -q "refs/tags/$tag^{commit}"); then
  [ "$local_tag" = "$commit" ] || die "a local tag $tag is on $(git rev-parse --short "$local_tag"), not on $what; delete it first"
fi

if [ "$dry" = yes ]; then
  echo "Would tag $what as $tag and push it to $remote."
  exit 0
fi
[ -n "${local_tag:-}" ] || git tag -a "$tag" -m "$tag" "$commit" || die "cannot tag $what"
git push -q "$remote" "refs/tags/$tag" || die "cannot push $tag to $remote"
echo "Tagged $what as $tag and pushed it to $remote; CI now creates the GitHub release."
