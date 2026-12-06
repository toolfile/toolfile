# @toolfile/toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them. It re-exports the npm package
`@toolfile/toolfile`.

```js
import { load } from "jsr:@toolfile/toolfile";

load("docs").dialogue?.decisions; // false
```

`load()` without an argument reads the working directory. It throws when a file is not a valid toolfile, and the message
names the file. Deno needs `--allow-read` and `--allow-env`.
