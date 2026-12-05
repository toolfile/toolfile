# Changelog

## [0.5.0] - 2026-12-05

### Added

- An Elixir package, `toolfile` on Hex, with `Toolfile.load(dir)`.
- A Haskell package, `toolfile` on Hackage, with `Toolfile.load dir`.

## [0.4.0] - 2026-11-30

### Added

- A .NET package, `Toolfile` on NuGet, with `Toolfile.Toolfile.Load(dir)`.
- A PHP package, `toolfile/toolfile` on Packagist, with `Toolfile\Toolfile::load($dir)`.
- A `Makefile` that runs every SDK's tests and publishes a release, with registry keys from the macOS keychain.

## [0.3.0] - 2026-11-30

### Added

- A Go module, `github.com/toolfile/toolfile`, with `toolfile.Load(dir)`.
- A Ruby gem, `toolfile`, with `Toolfile.load(dir)`.

## [0.2.0] - 2026-11-30

### Changed

- A reader ignores `issue_tracker` in `~/.toolfile` instead of failing the read. An unset `issue_tracker` now falls back
  to `internal_issue_tracker`, and then to the `origin` remote's tracker.

## [0.1.0] - 2026-11-29

### Added

- `SPEC.md` defines `.toolfile`: TOML settings for developer tools, read from the starting directory up to the home
  directory over `~/.toolfile`, with the nearest file winning, a table per tool, and the shared keys `issue_tracker`
  and `internal_issue_tracker`.
- SDKs that read a directory's settings: `@toolfile/toolfile` and `toolfile` on npm, with a `toolfile get` command,
  `toolfile` on PyPI and `toolfile` on crates.io.
