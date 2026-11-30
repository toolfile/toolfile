# toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```ruby
require 'toolfile'

Toolfile.load('docs').dig('dialogue', 'decisions') # false
```

`Toolfile.load` without an argument reads the working directory. It raises `Toolfile::Error` when a file is not a valid
toolfile, and the message names the file.

Needs Ruby 3.3 or later and the `tomlrb` gem.
