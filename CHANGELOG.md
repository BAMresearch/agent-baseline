# CHANGELOG

<!-- version list -->

## v0.3.2 (2026-12-29)

### Bug Fixes

- No trailing blanks in the templates; bin/check.sh refuses them
  ([`4c7648f`](https://github.com/BAMresearch/agent-baseline/commit/4c7648f4e7552ca709f4cf2dc0194ea7edfd27ac))


## v0.3.1 (2026-12-27)

### Bug Fixes

- **guidelines**: The CLI rule covers our scripts, also those without options
  ([`afd255e`](https://github.com/BAMresearch/agent-baseline/commit/afd255ef81c491899c2c0f2c9baec4077ef91238))

- **release**: Say what to do when GitHub refuses CI's release tag
  ([`d3fceeb`](https://github.com/BAMresearch/agent-baseline/commit/d3fceebf8e74c56728c01a18d16a44e35648e437))

### Continuous Integration

- Runs on main are not cancelled by a newer push
  ([`8048e74`](https://github.com/BAMresearch/agent-baseline/commit/8048e749fb193a1d56e109734f3d642607e00c87))

- Tag releases from CI, with the maintainer's tag as a fallback
  ([`d1cfa25`](https://github.com/BAMresearch/agent-baseline/commit/d1cfa25c8878c593ece7505366a3641bbbbd12be))

### Testing

- The frontmatter check explains itself through --help
  ([`a9f9fb4`](https://github.com/BAMresearch/agent-baseline/commit/a9f9fb4785669aadc1dfa93b4ca344ac01a3658c))


## v0.3.0 (2026-12-27)

### Bug Fixes

- **guidelines**: Approve the held run; the check's source; the ruleset as how it is enforced
  ([`12fcede`](https://github.com/BAMresearch/agent-baseline/commit/12fcedefd400b73435bbc9d42691f2672a854821))

### Continuous Integration

- Pin every action to a commit; Dependabot proposes new versions
  ([`30ddbe3`](https://github.com/BAMresearch/agent-baseline/commit/30ddbe336853941ed01098fc22f12a4c748294ad))

- Upstream check: look through all its issues; how to see every change
  ([`ef51264`](https://github.com/BAMresearch/agent-baseline/commit/ef512642b52b1c4046d16f864ec1ef5d75e61a7f))

- Upstream check: one fixed comparison, checked API calls, own issues only
  ([`6c667e7`](https://github.com/BAMresearch/agent-baseline/commit/6c667e75a55c0e6cf9f83348410de87fe8dcb102))

- Weekly check of ArjanCodes/agent-baseline for changes to review
  ([`5dce4b6`](https://github.com/BAMresearch/agent-baseline/commit/5dce4b6d7d97cb43f6e07b1827531935d3d25330))

### Documentation

- Codex review brief for the upstream check
  ([`00ffbce`](https://github.com/BAMresearch/agent-baseline/commit/00ffbce55b6dbeb134eadd9ef81b7380aa256594))

- Round 2 of the upstream check review brief
  ([`1b35ea5`](https://github.com/BAMresearch/agent-baseline/commit/1b35ea525a728a28e059301103b20fb317301c78))

- The upstream check and pinned actions in README, architecture and decisions
  ([`0d5ae01`](https://github.com/BAMresearch/agent-baseline/commit/0d5ae014518ae3258b67a6d431e0ca8c8a190d81))

### Features

- **guidelines**: Main changes only through pull requests with passing checks
  ([`dda0010`](https://github.com/BAMresearch/agent-baseline/commit/dda001040ef7fee2f3c37de07b01650450dc1766))


## v0.2.0 (2026-12-27)

### Features

- **guidelines**: Command-line tools explain themselves through --help
  ([`3dd8131`](https://github.com/BAMresearch/agent-baseline/commit/3dd8131eae9717e09add11c0e938467ab42a4c71))


## v0.1.0 (2026-12-23)

- Initial Release
