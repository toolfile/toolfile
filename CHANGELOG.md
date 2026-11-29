# Changelog

## [0.1.0] - 2026-11-29

### Added

- `SPEC.md` defines `.toolfile`: TOML settings for developer tools, read from the starting directory up to the home
  directory over `~/.toolfile`, with the nearest file winning, a table per tool, and the shared keys `issue_tracker`
  and `internal_issue_tracker`.
- SDKs that read a directory's settings: `@toolfile/toolfile` and `toolfile` on npm, with a `toolfile get` command,
  `toolfile` on PyPI and `toolfile` on crates.io.
