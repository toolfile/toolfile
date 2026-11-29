# @toolfile/toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```js
const { load } = require('@toolfile/toolfile');

load('docs').dialogue?.decisions; // false
```

`load()` without an argument reads the working directory. It throws when a file is not a valid toolfile, and the
message names the file and the line.

The package installs a `toolfile` command:

```sh
toolfile get dialogue.decisions --dir docs
```

It prints the value as JSON and exits 0. It exits 1 when the key is unset, and 2 on an error.

The package has no dependencies and needs Node.js 20 or later. A plugin that cannot run `npm install` can carry
`toolfile.js` as it is.
