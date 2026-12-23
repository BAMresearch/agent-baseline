# Current state

## Works

- Six shared skills: `guidelines`, `housekeeping`, `documentation`,
  `project-bundle`, `bsb`, `release`, with templates for a repository's
  own `project` skill, settings, sync workflow and project bundle.
- `bin/install.sh` installs and updates, tested by `tests/install.sh`.
- `bin/check.sh` checks the skills, the scripts and the architecture
  document.

## Not tried yet

- The sync workflow and the release workflow have not run on GitHub: the
  repository is not published yet.
- No project has taken the skills yet.

## Next steps

1. Review by a second model; publish as BAMresearch/agent-baseline; first
   release.
2. Pilot in one repository (event_timeline_tiled or ophyd-electrochemistry)
   on a branch: install, fill in the project skill, slim its `AGENTS.md`.
3. Then the other repositories: MoDaCor, keithley2460_ophyd,
   electrochemistry_bluesky, and Brian's Scattered Brain itself.
4. In Brian's Scattered Brain: the matching Paved Path changes, and a
   tool for the pass over all software and project concepts (the `bsb`
   skill, "Is the summary still true?").
