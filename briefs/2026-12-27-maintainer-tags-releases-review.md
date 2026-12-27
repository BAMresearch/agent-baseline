# Review: the maintainer pushes the release tag

Review only; change nothing. Name the file and line of each finding, with
P1 (breaks a release or loses one), P2 (wrong or misleading) or P3 (minor).

## Background

CI's `tag` job used to tag the merged release pull request with the
workflow token. GitHub refused the v0.3.0 tag: "refusing to allow a GitHub
App to create or update workflow `.github/workflows/ci.yml` without
`workflows` permission" (the tagged commit changed workflow files since
v0.2.0). The maintainer chose to push release tags themselves. The change
on this branch (`git diff origin/main`):

- `bin/tag-release.sh`: finds the commit on the remote's `main` that set
  the version in `pyproject.toml` (first-parent walk), tags it annotated
  `vX.Y.Z` and pushes the tag; `--dry-run`, `--remote`.
- `tests/tag-release.sh`, run by `bin/check.sh`.
- `.github/workflows/ci.yml`: runs on `v*` tag pushes; job `version` on
  `main` reports whether the current version is tagged; job
  `github-release` on a tag push creates the GitHub release; `release-pr`
  runs after either.
- `README.md`, `docs/architecture.md`, `docs/current-state.md`,
  `docs/decisions.md`, `.agents/skills/release/SKILL.md`.

The repository's `main` has a ruleset: pull requests only, required check
`check` from GitHub Actions. The release pull request is opened with the
workflow token, so its `pull_request` run waits for approval.

## Questions

1. `ci.yml`: does each event run the right jobs? Walk through: a push to
   `main` that merges a release pull request (tag not there yet); a push
   to `main` while the version is untagged; a push to `main` after the
   tag exists; a tag push; a pull request; `workflow_dispatch`. Is the
   `if:` of `release-pr` right when a needed job is skipped or fails? Can
   `release-pr` open a release pull request for a version that was just
   merged but is not yet tagged?
2. On a tag push, does `release-pr` (which checks out `main`) work, and
   does python-semantic-release see the new tag?
3. `bin/tag-release.sh`: can it tag the wrong commit (a version set in a
   side branch, a version changed back, a repository whose history has
   no `pyproject.toml` in a parent)? Is the `git ls-remote` check of an
   existing tag right for annotated and lightweight tags? Anything that
   is not POSIX sh?
4. Do the tests cover what matters? What is missing?
5. Are the docs and the skill accurate, and is anything stated more
   firmly than the evidence (one refused push, and community reports)?
   The skill is shared with other repositories that still tag from CI.
6. Anything else that would break the next release (v0.3.1, pull request
   #12, opened before this change)?

## Round 2

Round 1's findings were applied, and the design changed with the
maintainer: CI's `tag` job tags the release merge again, and creates the
GitHub release with the new `bin/github-release.sh`. When GitHub refuses
the tag, the job fails and says to run `bin/tag-release.sh`; that tag's
push runs `github-release`, then `release-pr`. `release-pr` now checks
that main's version is tagged before preparing anything. The cause of the
refusal is stated as a user's unconfirmed report
(community discussion 151442). `tag-release.sh` refuses a shallow clone.

Review the branch again (`git diff origin/main`) with questions 1 to 6
above, and also:

7. The `tag` job's paths: the version set and the tag pushed; the push
   refused; the tag present without a release (a re-run, or the
   maintainer's tag); the version untagged on a later commit. Are the
   outputs `tagged` and `new` right in each, and does `release-pr` run
   only when it should?
8. `bin/github-release.sh` and `tests/github-release.sh`.

Round 2 findings applied: `release-pr` requires the `tag` job to have
succeeded; the skill's fallback names the release and publishing that a
repository without a tag-push release job must still do; the sources row
marks the new guidance as baseline only.
