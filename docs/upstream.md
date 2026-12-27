# Upstream

This baseline started from
[ArjanCodes/agent-baseline](https://github.com/ArjanCodes/agent-baseline)
(see [decisions.md](decisions.md)). Its later changes are reviewed here,
and taken over by pull requests when they fit. Every Monday,
`.github/workflows/upstream.yml` runs `bin/upstream.sh`, which compares
upstream's `main` with the commit below and keeps one issue open that
lists what is new; the issue closes once this line names upstream's newest
commit.

Reviewed up to commit 9930a1a3458d74a3fa1ae61ad0d8bc082c3576ea (2026-12-23, upstream v1.0.0 and two fixes after it).

After a review, move that line to the newest commit reviewed, and add the
review below, newest first: what was taken, what is proposed and waits for
the maintainer, and what was left out, with the reason.

## Reviews

### 2026-12-27: 46e832c to 9930a1a (upstream v1.0.0)

- **Taken:** every action a workflow uses is pinned to a commit, with its
  version as a comment, and Dependabot (`.github/dependabot.yml`) proposes
  new versions as pull requests (upstream 7c0fdb1).
- **Proposed, waiting for the maintainer:** pin the sync workflow to a
  release's commit in each project (`sync-skills.yml@<commit> # vX.Y.Z`),
  take the skills from that same commit, and let Dependabot move the pin
  (upstream 7c0fdb1, 17f90e3). A Dependabot pull request may change
  workflow files, which the workflow token may not; that is why the
  callers here name `@main` (decisions.md, "Distribution"). Pinning would
  end that trust in this repository's `main`, and the sync would run on a
  change of the pin or the settings instead of weekly. It changes what
  every project's calling workflow must say, so it is a release of its
  own.
- **Proposed, waiting for the maintainer:** split the sync workflow so
  that the only baseline code it runs (here: the release's installer)
  runs in a job that can only read, and the job holding the write token
  runs no baseline code; both jobs use the source commit resolved once
  (upstream 7c0fdb1). Here the installer already runs on a scratch copy
  without credentials, but in the same job as the token.
- **Noticed, older than this interval:** upstream's sync approves the
  held check runs of the pull request it opens (`actions: write`), so
  that required checks can pass without a hand-started run. It was there
  at 46e832c already. Worth taking once projects require checks before
  merging.
- **Left out:** `merge.sh` refusing to merge when a check was cancelled
  (d97cfa1): agents do not merge here. The tag-triggered `release.yml`
  (7c0fdb1): releases here come from python-semantic-release in `ci.yml`.
  The `release.sh` tag filter: no `release.sh` here.
