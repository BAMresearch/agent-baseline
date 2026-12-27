# Current state

## Works

- Six shared skills: `guidelines`, `housekeeping`, `documentation`,
  `project-bundle`, `bsb`, `release`, with templates for a repository's
  own `project` skill, settings, sync workflow and project bundle.
- Published as BAMresearch/agent-baseline; releases v0.1.0 and v0.2.0,
  made by CI with python-semantic-release through a release pull request.
- `bin/install.sh` installs and updates, tested by `tests/install.sh`.
  event_timeline_tiled took the skills at v0.1.0 (its pull request #15).
- `bin/check.sh` checks the skills, the scripts and the architecture
  document, and runs the tests.

## Not tried yet

- The weekly upstream check (`.github/workflows/upstream.yml`) and
  Dependabot have not run on GitHub yet.
- The sync workflow has not yet proposed a newer release to a project.

## Next steps

1. The other repositories: MoDaCor, keithley2460_ophyd,
   electrochemistry_bluesky, ophyd-electrochemistry, and Brian's
   Scattered Brain itself.
2. Decide on the upstream proposals in `docs/upstream.md`: pinning the
   sync workflow to a release's commit, and approving the sync's held
   check runs.
