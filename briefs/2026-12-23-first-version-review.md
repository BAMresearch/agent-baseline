# Review brief: the first version of agent-baseline (2026-12-23)

Review only: change no files. Report findings as a numbered list, most important first, each with the file and line, what is wrong, why it matters, and the smallest fix.

## What to review

The whole repository at commit 1cb50ef: the six shared skills in `.agents/skills/` (with their references, templates and scripts), `bin/install.sh`, `bin/check.sh`, `tests/install.sh`, `.github/workflows/sync-skills.yml`, `.github/workflows/ci.yml`, `README.md`, `AGENTS.md` and `docs/`.

## Background

These skills are to be installed into the maintainer's projects (MoDaCor, event_timeline_tiled, ophyd-electrochemistry, keithley2460_ophyd, electrochemistry_bluesky, Brian's Scattered Brain and others), replacing the working rules their `AGENTS.md` files repeat. Agents in those projects will follow them, so a wrong rule spreads to every project. The design and its reasons are in `docs/decisions.md`.

The rules must come from the maintainer's own practice, as recorded in Brian's Scattered Brain, `/Users/bpauw/Code/Brians-Scattered-Brain/bundle/paved-path/programming/` (read-only for you). `.agents/skills/guidelines/references/sources.md` maps each section to its concept. Items marked "baseline only" were adopted by the maintainer from ArjanCodes/agent-baseline. The maintainer's new rules, in their words:

- 2026-12-22: "new code and new projects should be summarized in BSB, and ... we should regularly check whether the BSB is still up-to-date (e.g. whether code has been deprecated and therefore is no longer maintained or active)".
- 2026-12-23: "Projects should be documented, documentation should be kept up to date, architecture should be visualised in a mermaid diagram (also kept up to date), and a project-local knowledge bundle is to be constructed with the concepts that have been investigated in the course of the project (i.e. a tentatively organised, interlinked preliminary distillation of the chat logs)."

## Look for

1. **Faithfulness.** A rule in a skill that the cited BSB concept does not support, states more strongly or more weakly, or contradicts; a rule that is neither in BSB nor marked "baseline only" in `sources.md`; one of the maintainer's rules above that is missing or distorted. Compare against the concept files themselves.
2. **Contradictions and gaps between skills**, and between the skills and the templates; places where an agent would not know what to do.
3. **Triggering.** Whether each skill's `description` would make an agent load it at the right moments, and not at wrong ones.
4. **Bugs in the scripts and workflows**: `bin/install.sh` (idempotence, never overwriting a project's own files, the settings parser, the AGENTS.md block, symlinks), `bin/check.sh`, `.agents/skills/documentation/check-architecture.sh`, `tests/install.sh` (cases that are missing), the sync and CI workflows (they will run on GitHub, which has not been tried yet).
5. **Security**: injection through `.agents/settings.yml` values into `sed`, `$GITHUB_OUTPUT` or a shell; token permissions; anything a pull request from outside could abuse; the trust placed in `@main` (see `docs/decisions.md`).
6. **Names of people, host names, credentials or details of unpublished work** anywhere in the repository.
7. **Anything overkill**: rules, files or machinery the maintainer's projects do not need. Prefer the simpler solution.
