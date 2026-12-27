# Architecture

Describes commit 15615cc (2026-12-27).

The shared skills live in this repository and are copied into each
project repository, at a pinned release, by one script: run by hand for
the first install, and weekly by a workflow that proposes the update as a
pull request. Agents in the project read the copies.

```mermaid
flowchart LR
  bsb["Brian's Scattered Brain: Paved Path"] -- "rules, in the maintainer's words" --> skills
  subgraph baseline["agent-baseline"]
    skills["Shared skills"]
    templates["Templates"]
    install["Installer"]
    ci["CI and releases"]
  end
  skills --> install
  templates --> install
  ci -- "release tag" --> sync
  upstream["ArjanCodes/agent-baseline"] -. "weekly: new commits, as an issue" .-> watch["Upstream check"]
  watch -. "reviewed; adopted by pull request" .-> skills
  install -- "first install, by hand" --> project
  sync["Sync workflow"] -- "runs the installer; pull request" --> project
  subgraph project["A project repository"]
    copies["Skill copies and record"]
    own["Own files: project skill, settings, AGENTS.md block"]
  end
  project -- "agents read" --> agents["Claude Code, Codex"]
  project -. "summaries, staleness findings (proposed)" .-> bsb
```

## Parts

- **Shared skills** (`.agents/skills/`): one folder per skill, each with
  a `SKILL.md`, and references, templates or scripts beside it. Reachable
  as `.claude/skills` through a link.
- **Templates** (`.agents/skills/guidelines/templates/`): a project's own
  `project` skill, `settings.yml`, the calling workflow `sync-caller.yml`,
  and the block for `AGENTS.md`; the project bundle's templates are in
  `.agents/skills/project-bundle/templates/`.
- **Installer** (`bin/install.sh`): copies the shared skills into a
  project and records the commit and the skills in a file `.baseline`
  in the project's skills folder; creates the project's own files only
  when they are missing. Tested by `tests/install.sh`.
- **Sync workflow** (`.github/workflows/sync-skills.yml`): a reusable
  workflow that a project calls weekly. It moves the project's pinned
  release to the newest one, runs the installer with `--skills-only`, and
  opens a pull request; it never merges.
- **CI and releases** (`.github/workflows/ci.yml`): runs `bin/check.sh`;
  on `main`, python-semantic-release prepares a release pull request;
  merging it tags the merge and creates the GitHub release
  (`bin/github-release.sh`). Should GitHub refuse the tag, the
  maintainer pushes it with `bin/tag-release.sh`, and the tag's push
  creates the release. Tested by `tests/github-release.sh` and
  `tests/tag-release.sh`.
- **Upstream check** (`.github/workflows/upstream.yml`, `bin/upstream.sh`):
  weekly, compares ArjanCodes/agent-baseline with the commit last
  reviewed (`docs/upstream.md`) and keeps one issue open listing what is
  new. It writes only that issue. Tested by `tests/upstream.sh`.
- **Action updates** (`.github/dependabot.yml`): the workflows pin each
  action to a commit; Dependabot proposes new versions as pull requests.
- **Checks** (`bin/check.sh`): the skills' frontmatter, the paths and
  skill names the skills mention, the shell scripts, this document
  (`.agents/skills/documentation/check-architecture.sh`), and the
  tests of the installer, the architecture check and the upstream check.

## Boundaries

- A project's own files (`project` skill, settings, `AGENTS.md` outside
  the marked block, `CLAUDE.md`) belong to the project; the installer and
  the sync never change them.
- The rules come from Brian's Scattered Brain; this repository does not
  invent them (`AGENTS.md`).
- Upstream changes come in only through a reviewed pull request; the
  upstream check never changes the skills.
- Changes to Brian's Scattered Brain are only proposed from here, and made
  in that repository after the maintainer agrees (the `bsb` skill).
