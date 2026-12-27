# Repository instructions

These instructions apply to human contributors and to coding agents.

This repository holds the shared agent skills for the maintainer's
projects, in `.agents/skills/` (also reachable as `.claude/skills/`). They
are installed into other repositories by `bin/install.sh` and kept there
by the sync workflow `.github/workflows/sync-skills.yml`. See
[README.md](README.md), the plan of the parts in
[docs/architecture.md](docs/architecture.md), and why things are as they
are in [docs/decisions.md](docs/decisions.md).

The shared skills apply here too: read `.agents/skills/guidelines/SKILL.md`
before the first change. This file holds what is specific to this
repository.

## Writing the skills

- The rules come from the Paved Path of Brian's Scattered Brain
  (`bundle/paved-path/programming/`), and only from what the maintainer has
  said or written. Do not add a rule from general knowledge: propose it.
  Keep `.agents/skills/guidelines/references/sources.md` in step: every
  section names its BSB concept, or says "baseline only".
- Skills are instructions for agents in other repositories: state each
  rule once, plainly, in the skill where an agent will look for it. Name
  other skills as "the `NAME` skill" and files by their path from the
  repository root (`.agents/skills/...`); `bin/check.sh` checks both.
- Each skill states its rules in full, so that the baseline works without
  Brian's Scattered Brain: others may use it on its own. Link the BSB
  concept a rule comes from as its source (in `sources.md`), never as a
  replacement for the rule.
- No names of people other than the maintainer, no host names, and no
  details of unpublished work, in skills, templates or examples.
- An adapted file from ArjanCodes/agent-baseline keeps the notice at its
  top, and README's "Credit" lists it.
- `bin/install.sh` never overwrites a repository's own files, except the
  marked block in `AGENTS.md`. The sync workflow never merges.

## Checks

- `sh bin/check.sh` before reporting work as done or committing. It runs
  the skill checks, `sh -n` and shellcheck (when installed) on the
  scripts, the architecture check, and `tests/install.sh`.
- A change to `bin/install.sh` gets a case in `tests/install.sh`.
- Every action a workflow uses is pinned to a commit, with its version as
  a comment (`uses: owner/action@<commit> # vX.Y.Z`). Dependabot
  (`.github/dependabot.yml`) proposes new versions as pull requests.

## Git

- Conventional Commits (the `release` skill). A change in a skill's rules
  is `feat:` or `enh:` (minor); a correction is `fix:`; wording only is
  `docs:`.
- Push to branches other than `main`; the maintainer merges and releases.
