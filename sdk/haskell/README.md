# toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```haskell
import qualified Data.Map as Map
import qualified Data.Text as Text
import Toolfile (load)

main = do
  settings <- load "docs"
  print (Map.lookup (Text.pack "dialogue") settings)
```

`load` returns a map from keys to `toml-parser` values. It throws `ToolfileError` when a file is not a valid toolfile,
and the message names the file.
