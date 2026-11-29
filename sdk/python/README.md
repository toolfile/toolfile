# toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```python
import toolfile

toolfile.load('docs').get('dialogue', {}).get('decisions')  # False
```

`load()` without an argument reads the working directory. It raises `ValueError` when a file is not a valid toolfile,
and the message names the file.

The package has no dependencies and needs Python 3.11 or later, for `tomllib`.
