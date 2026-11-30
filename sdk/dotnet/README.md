# Toolfile

Reads the `.toolfile` settings for a directory, merged so that the nearest file wins, as the
[specification](https://github.com/toolfile/toolfile/blob/main/SPEC.md) defines them.

```csharp
var settings = Toolfile.Toolfile.Load("docs");
var dialogue = (Dictionary<string, object?>)settings["dialogue"]!;
var decisions = (bool)dialogue["decisions"]!; // false
```

`Load()` without an argument reads the working directory. It throws `ToolfileException` when a file is not a valid
toolfile, and the message names the file. Values are `string`, `long`, `bool`, `List<object?>` and
`Dictionary<string, object?>`.
