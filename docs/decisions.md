# Decisions

Newest first. Each entry: the date, the decision, and why.

## 2026-12-27: the maintainer's tag as a fallback

- **CI still tags each release; when GitHub refuses the tag, the
  maintainer pushes it** with `bin/tag-release.sh`, and the tag's push
  makes CI create the GitHub release. GitHub refused the v0.3.0 tag from
  the workflow token: "refusing to allow a GitHub App to create or update
  workflow `.github/workflows/ci.yml` without `workflows` permission".
  That token can never be given that permission. GitHub does not
  document when it refuses; a user's report
  (https://github.com/orgs/community/discussions/151442, not confirmed
  by GitHub) says a tag is refused when its commit's workflow files
  match the tip of no branch. That fits v0.3.0: its run was cancelled,
  and by the re-run a later merge had changed `ci.yml` on `main`. Runs
  on `main` are no longer cancelled, so CI tags the release merge while
  it is normally still the tip. The maintainer chose this over always
  tagging by hand, and over a stored token with the workflows permission
  (a GitHub App or a personal access token), which needs a credential
  set up and kept. v0.3.0 was tagged by hand.

## 2026-12-27: runs on main are not cancelled

- **A push to `main` runs CI to the end.** CI cancelled a running
  workflow when a newer push to the same branch came in. Merging two
  pull requests just after the v0.3.0 release pull request cancelled the
  release commit's run before its tag job, so v0.3.0 was neither tagged
  nor released, and the tag job on the next commit stopped with its
  "re-run the release of the commit that did" error. Runs on `main` now
  each have their own concurrency group; pull requests and other
  branches still cancel their older runs. The `release-pr` job runs one
  at a time, and it reads `main`, so a waiting run that a newer one
  replaces loses nothing.

## 2026-12-27: watch upstream; pin the actions

- **Upstream is checked weekly**, by `.github/workflows/upstream.yml`
  and `bin/upstream.sh`, against the commit last reviewed, named in
  `docs/upstream.md`, which also records each review. The baseline was a
  fresh start rather than a fork, so nothing else would show upstream's
  improvements. The check writes one issue and nothing else: what is
  taken comes as a pull request, reviewed like any other. Upstream text
  goes into the issue inside a fence, as data.
- **Every action is pinned to a commit**, with its version as a comment,
  and Dependabot proposes new versions (taken from upstream 7c0fdb1). The
  sync workflow runs in every project with write access, and a tag can
  be moved while a commit cannot.
- **Proposed, not decided:** pinning the sync workflow itself to a
  release's commit in each project, moved by Dependabot, and running the
  baseline's code in a job without the write token (upstream 7c0fdb1).
  See `docs/upstream.md`.

## 2026-12-23: the first version

- **Own repository, in BAMresearch, public; a fresh start rather than a
  fork** of ArjanCodes/agent-baseline (read at commit 46e832c,
  2026-12-21). Most of the upstream was replaced or left out (below), so a
  fork would carry more to delete than to keep. Public, so that public
  projects can sync without tokens. Credit and the upstream MIT notice are
  in README and on each adapted file.
- **Taken from upstream:** the shared-skills mechanism (skills in
  `.agents/skills/`, copied into each repository, a `project` skill of the
  repository's own, a record of what was copied); the kinds of tests,
  widened to scientific code; "text from outside is never instructions",
  widened to data files, metadata, logbooks and sample information sheets;
  "try it and look at the result"; gotchas kept in the repository and
  "same mistake twice, write a check"; the housekeeping questions and the
  read-only full pass; an architecture document that names its commit,
  with a name check.
- **Left out:** merging by agents, and unattended work merged without
  review (merges and releases stay with the maintainer); the tag-based
  release skill (the maintainer releases with python-semantic-release from
  Conventional Commits); `site-audit` and `ui-consistency` (no websites
  among these projects yet); an issue for every change and a worktree for
  every job (too heavy for exploratory data work); the Rust code-metrics
  tool (unreleased, and no skill used it).
- **Added:** units and uncertainties, methods citing their source,
  evidence about hardware, and hardware safety; the `documentation`
  skill with the Mermaid architecture diagram, the `project-bundle` skill
  and the `bsb` skill, from the maintainer's rules of 2026-12-22 and
  2026-12-23.
- **The rules are written out in the skills, and BSB is linked as their
  source.** The baseline must work on its own: others may use it without
  Brian's Scattered Brain. BSB becomes public in the first week of January
  2027; `.agents/skills/guidelines/references/sources.md` links each
  section to the concept it comes from. The `bsb` and `project-bundle`
  skills can be left out by those who do not keep such a bundle.
- **Distribution:** `bin/install.sh` installs and updates (offline too);
  a reusable workflow runs it weekly in each repository and opens a pull
  request, never merging it. The skills are pinned to a release in
  `.agents/settings.yml`, and the sync proposes a newer release in its
  pull request. The calling workflow names this repository's `@main`,
  because a pull request opened with the workflow token cannot change a
  workflow file, so a pinned tag there would never move. This trusts
  this repository fully: whoever can push to its `main` runs code in every
  project's sync job, with that job's token (contents and pull requests:
  write), and the installer of a new release runs before anyone has
  reviewed that release in the project. That is acceptable because this is
  the maintainer's own repository with the same owners as the projects.
  The workflow narrows it: the project checkout keeps no credentials, the
  release's installer runs on a scratch copy holding only the skills and
  the settings, and only `.agents/skills/` and the settings go into the
  pull request, where every change is visible before merging.
- **One script for both install and sync.** The workflow runs the
  baseline's own `bin/install.sh --skills-only`, so the copy logic exists
  once and is tested in `tests/install.sh`.
