# toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```rust
let settings = toolfile::load("docs")?;
let decisions = settings
    .get("dialogue")
    .and_then(|dialogue| dialogue.get("decisions"))
    .and_then(toolfile::Value::as_bool); // Some(false)
```

`load` returns a `toml::Table`, which the crate re-exports as `toolfile::Table`. Its `Error` names the file that is not a
valid toolfile.
