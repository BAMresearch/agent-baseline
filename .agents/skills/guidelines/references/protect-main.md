# Protect `main`

How to make `main` accept changes only through pull requests with
passing checks (the `guidelines` skill, "Git"). The maintainer sets it
up; it needs admin rights on the repository.

The ruleset in `.agents/skills/guidelines/templates/ruleset-main.json`
is the one this baseline's own repository uses. It applies to the
default branch and:

- blocks deleting it and force-pushing to it;
- requires a pull request, with 0 approvals: a maintainer working alone
  cannot approve their own pull request, so more would lock them out;
- requires the CI check named `check` to pass;
- lets nobody bypass it.

## With gh

Put the name of the repository's own CI job in `"context"` first (as
`gh pr checks` shows it), then:

```sh
gh api -X POST repos/OWNER/REPO/rulesets \
  --input .agents/skills/guidelines/templates/ruleset-main.json
```

## In the browser

Settings, Rules, Rulesets, New ruleset, New branch ruleset:

1. Name it ("main: pull requests only"); Enforcement: Active.
2. Target branches: Add target, Include default branch.
3. Leave the bypass list empty.
4. Tick "Restrict deletions", "Block force pushes", "Require a pull
   request before merging" (0 approvals) and "Require status checks to
   pass", and add the CI job.
5. Save.

## Afterwards

- A direct `git push` to `main` is refused; a pull request whose checks
  pass can be merged.
- A pull request opened with the workflow token (a release pull request,
  the skills sync) does not start its checks by itself. Start CI on its
  branch from the Actions tab, or approve the held run on the pull
  request, before it can merge.
- Workflows that push tags or other branches are not affected.
