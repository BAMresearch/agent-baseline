# Review: weekly upstream check, pinned actions, first upstream review

Review only: change no files. Report findings with file and line, most
severe first, and say for each whether it is a defect, a risk or a nit.

## What changed (branch feat/upstream-watch, commits after 1391c79)

- `bin/upstream.sh`, `tests/upstream.sh`, `.github/workflows/upstream.yml`:
  a weekly job that compares ArjanCodes/agent-baseline `main` with the
  commit named in `docs/upstream.md` and keeps one issue open (create,
  edit, close).
- `.github/dependabot.yml`; every `uses:` in `.github/workflows/` pinned
  to a commit with the version as a comment.
- `docs/upstream.md` (the first review of upstream 46e832c..9930a1a),
  `docs/decisions.md`, `docs/architecture.md`, `docs/current-state.md`,
  `README.md`, `AGENTS.md`, `bin/check.sh`.

## Questions

1. Does `bin/upstream.sh` do what its header says in every case: no new
   commits, new commits, a diverged upstream, a reviewed commit that no
   longer exists, more than 250 commits or 300 files, an API error in the
   middle? Can it open a second issue, close the wrong one, or leave a
   stale one open? Is it POSIX sh (it runs under `sh` on ubuntu-latest,
   which is dash)?
2. Can upstream text (commit messages, file names) mention people, link,
   or break out of the fence in the issue body? Can it reach a shell?
3. Is the workflow's token as narrow as it can be? Does anything else in
   the workflow run with more rights than needed?
4. Are the pinned commits the commits of the tags named in the comments
   (actions/checkout v7.0.1, astral-sh/setup-uv v10.4.2,
   peter-evans/create-pull-request v8.1.4)? Will Dependabot keep the
   comments in step with this format?
5. Is `docs/upstream.md` a fair account of upstream's changes between
   46e832c and 9930a1a? A clone of upstream is at
   `/private/tmp/claude-501/s/563481112198/scratchpad/upstream/ab`
   (`git diff 46e832c origin/main`). Is anything worth taking missed, or
   anything misdescribed?
6. Do README, architecture, decisions and current-state agree with the
   code and with each other? Does the Mermaid diagram parse?
7. Do the tests actually catch a broken script (would they fail if, say,
   the fence were removed or the close branch never ran)?

## Round 2 (commit 6c667e7)

The findings of round 1 are applied in 6c667e7. Check that each is fixed
and that the fixes added no new problem: the fixed comparison
(`commits/<branch>` then `compare/<reviewed>...<sha>`), checked gh calls
and the lookup in the main shell, label plus marker, closing copies,
`behind` as an error, the 300-file note, the concurrency group, stdin of
`gh issue close` inside the read loop, and the corrected
`docs/upstream.md`. Run `sh tests/upstream.sh < /dev/null` if you can.
Report only what is still wrong or new.
