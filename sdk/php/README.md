# toolfile/toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```php
use Toolfile\Toolfile;

Toolfile::load('docs')['dialogue']['decisions']; // false
```

`Toolfile::load()` without an argument reads the working directory. It throws `Toolfile\ToolfileException` when a file
is not a valid toolfile, and the message names the file.

Needs PHP 8.2 or later.
