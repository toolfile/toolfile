# toolfile

A `.toolfile` holds settings for developer tools, in TOML. A tool reads the files in the directory it runs in and in
the directories above it, merged so that the nearest file wins, with your defaults in `~/.toolfile` below them all.

```toml
# Settings for developer tools: https://github.com/toolfile/toolfile
issue_tracker = "gh://example/project"

[dialogue]
decisions = true
```

Each tool reads the table named after it, plus the shared keys that [SPEC.md](SPEC.md) defines. A new tool needs no
change to the specification.

## SDKs

Each SDK reads the settings for a directory into the language's own dictionary type:

| Language   | Package                     | Call                                      |
| ---------- | --------------------------- | ----------------------------------------- |
| JavaScript | `@toolfile/toolfile` on npm | `require('@toolfile/toolfile').load(dir)` |
| Python     | `toolfile` on PyPI          | `toolfile.load(dir)`                      |
| Rust       | `toolfile` on crates.io     | `toolfile::load(dir)`                     |
| Go         | `github.com/toolfile/toolfile` | `toolfile.Load(dir)`                    |
| Ruby       | `toolfile` on RubyGems      | `Toolfile.load(dir)`                      |
| .NET       | `Toolfile` on NuGet         | `Toolfile.Toolfile.Load(dir)`             |
| PHP        | `toolfile/toolfile` on Packagist | `Toolfile\Toolfile::load($dir)`     |
| Elixir     | `toolfile` on Hex           | `Toolfile.load(dir)`                      |
| Haskell    | `toolfile` on Hackage       | `Toolfile.load dir`                       |

`toolfile` on npm is the same reader under an unscoped name, so that `npx toolfile` works. `@toolfile/toolfile` on JSR
re-exports the npm package for Deno.

The npm package also installs a `toolfile` command, for scripts and for languages without an SDK:

```sh
toolfile get dialogue.decisions --dir docs
```

It prints the value as JSON and exits 0. It exits 1 when the key is unset, and 2 on an error.

## Tests

[tests/cases.json](tests/cases.json) holds the cases that every SDK runs: the files to write, the directory to read, and
the settings or the error expected. A change to the format changes this file first, so that the SDKs cannot drift apart.

`make test` runs every suite. `make release` tags `v` plus the version in `VERSION` and publishes every package; the
`Makefile` says where each registry's key comes from.

## License

Apache 2.0. See [LICENSE](LICENSE).
