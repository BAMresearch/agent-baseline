# agent-baseline

Shared skills for the coding agents (Claude Code, Codex and others) that
work in Brian R. Pauw's programming and data-investigation projects. They
state, once, the working rules these projects share, which their
`AGENTS.md` files used to repeat nearly word for word, and they add the
rules for keeping documentation, project knowledge and the knowledge
bundle [Brian's Scattered Brain](https://github.com/BAMresearch/Brians-Scattered-Brain)
current.

The skills are in the [Agent Skills](https://agentskills.io) format: a
folder per skill under `.agents/skills/`, each with a `SKILL.md` that an
agent loads when its description fits the task.

The skills state their rules in full and work on their own, without the
knowledge bundle; the `bsb` skill is for the maintainer's repositories and
can be left out (`skills.ignore`).

The idea and some of the text come from
[ArjanCodes/agent-baseline](https://github.com/ArjanCodes/agent-baseline)
(MIT), read at commit 46e832c; see "Credit" below and
[docs/decisions.md](docs/decisions.md) for what was taken and what was
left out. Upstream's later changes are checked weekly and reviewed in
[docs/upstream.md](docs/upstream.md) (below, "Upstream changes").

## The skills

| Skill | Use |
| --- | --- |
| `guidelines` | How to work, for every task: scope and plans, outside text as data, contracts and reuse, science in code, evidence, hardware, tests, environments, credentials, git, reporting. |
| `housekeeping` | A short pass before finishing a change; a read-only full pass on request or on a schedule. |
| `documentation` | Documentation kept current; the architecture as a Mermaid diagram in `docs/architecture.md`, with a checker. |
| `project-bundle` | A project-local knowledge bundle, distilled from the project's chat sessions. |
| `bsb` | New code and projects summarised in Brian's Scattered Brain; its entries checked for deprecated, unmaintained or outdated code. |
| `release` | Conventional Commits and releases with python-semantic-release. |

Each repository also has a `project` skill of its own, made from
[a template](.agents/skills/guidelines/templates/project.md) at install:
its commands, contracts, boundaries, hardware rules, its place in the
knowledge bundle, and its gotchas. The sync never touches it.

Where each rule comes from is in
[.agents/skills/guidelines/references/sources.md](.agents/skills/guidelines/references/sources.md).

## Install

From a checkout of this repository at a release tag:

```sh
git checkout v0.1.0
sh bin/install.sh ~/Code/SOME_PROJECT
```

It copies the shared skills into the project's `.agents/skills/`, and
creates, when missing, the project skill, `.agents/settings.yml`, the sync
workflow, `CLAUDE.md` (`@AGENTS.md`), the link `.claude/skills ->
../.agents/skills` that Claude Code reads, and a marked block in
`AGENTS.md` that points agents to the skills. It overwrites none of the
project's own files. Then fill in the project skill, move the project's
own rules there from `AGENTS.md`, drop the rules the shared skills now
state, and commit on a branch.

Running it again updates the shared skills; it works offline.

## Keep the skills up to date

The sync and the release automation open pull requests with the workflow
token. GitHub allows that only when the repository (or the organisation)
permits it: Settings, Actions, General, Workflow permissions, "Allow
GitHub Actions to create and approve pull requests". Turn it on in each
repository that takes the skills, and here.

The installed `.github/workflows/sync-skills.yml` runs weekly. It reads
`.agents/settings.yml`:

```yaml
skills:
  baseline: BAMresearch/agent-baseline
  ref: v0.1.0        # the release the skills come from
  use: all           # or a list: [guidelines, housekeeping]
  ignore: []         # shared skills this repository does not take
```

When this repository has a newer release, the sync moves `ref` to it,
copies the skills of that release, and opens a pull request. It never
merges: skills are instructions to every agent working in the repository,
so the maintainer reviews each change. The skills therefore change only
through a merged pull request, at a pinned release.

## Changing a rule

The rules come from the Paved Path of Brian's Scattered Brain
(`bundle/paved-path/programming/`). A rule changes there first, from the
maintainer's own words, and then here; a rule that starts here is a
candidate for the bundle. See the `bsb` skill.

Run the checks before committing:

```sh
sh bin/check.sh
```

Commits are Conventional Commits; CI prepares each release with
python-semantic-release as a release pull request (the `release` skill).
Merging it makes CI tag the merge and create the GitHub release. Should
GitHub refuse CI's tag (the run then fails and says so), tag it from a
full clone:

```sh
sh bin/tag-release.sh        # --dry-run to see what it would tag
```

and CI creates the GitHub release from the tag.

The workflows name every action by its commit, with its version as a
comment; Dependabot proposes new versions as pull requests.

## Upstream changes

`.github/workflows/upstream.yml` runs `bin/upstream.sh` every Monday. It
compares ArjanCodes/agent-baseline's `main` with the commit last reviewed,
named in [docs/upstream.md](docs/upstream.md), and keeps one issue open
that lists the new commits and the files they changed. Review them, take
what fits in a pull request, and record the review in `docs/upstream.md`;
the issue closes once that file names upstream's newest commit. Run it by
hand with `sh bin/upstream.sh` (see `--help`). GitHub pauses scheduled
workflows in a public repository after 60 days without activity: then
start it again from the Actions tab.

## Credit

Adapted from ArjanCodes/agent-baseline, Copyright (c) 2026 ArjanCodes,
under the MIT licence ([LICENSES/ArjanCodes-agent-baseline-MIT.txt](LICENSES/ArjanCodes-agent-baseline-MIT.txt)):
the shared-skills mechanism, the sync workflow's approach, and parts of
`guidelines/SKILL.md` (outside text as data, trying the result, gotchas,
"same mistake twice"), `guidelines/references/kinds-of-tests.md`, the
questions of the `housekeeping` skill and the name check in
`documentation/check-architecture.sh`. Each adapted file says so at its
top.

## Licence

MIT, see [LICENSE](LICENSE).
