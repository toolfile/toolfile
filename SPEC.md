# The .toolfile format

A `.toolfile` holds settings for developer tools: one table per tool, and a few keys that several tools share. Files in
a directory and in the directories above it merge, and the file nearest to the directory a tool runs in wins.

The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are to be interpreted as described in RFC 2119.

**Status: proposal.** Nothing here is settled until a tool implements it.

## The file

1. A toolfile is a file named `.toolfile`, encoded as UTF-8 and written in [TOML 1.0.0](https://toml.io/en/v1.0.0).
2. A value MUST be a string, an integer, a boolean, an array or a table. A reader MUST refuse a float, a date-time, a
   date and a time, and SHOULD suggest a string instead.
3. A reader MUST accept comments, `[table]` headers, bare, quoted and dotted keys, basic and literal strings on one line,
   decimal integers, booleans, and arrays of these values, which MAY span lines.
4. A reader MAY refuse other TOML syntax, such as multi-line strings, inline tables, arrays of tables and integers
   written in hexadecimal, octal or binary. It MAY refuse an integer outside ±9007199254740991. When it refuses a file,
   it MUST name the file, and SHOULD name the line.
5. A file SHOULD open with a comment that links this specification, because its name does not say what reads it:

   ```toml
   # Settings for developer tools: https://github.com/toolfile/toolfile
   ```

Rules 3 and 4 let two readers differ in what they refuse. They never let two readers return different values for the
same files.

## Where the files are

6. A reader starts in a directory: the working directory, unless its caller names another. It compares directories by
   their real paths, with symbolic links resolved.
7. The walk reads `.toolfile` in the starting directory and in each directory above it. It stops at the home directory,
   without reading it, or after the filesystem root.
8. The user file is `.toolfile` in the home directory. It is the lowest level, below every file the walk read.
9. A missing file is not an error. A file that exists and cannot be read or parsed MUST fail the read, and a reader MUST
   NOT skip it.

Under the home directory, nothing above the home directory is read. Outside it, for example in `/srv/build`, the walk
goes up to `/` and the user file is still the lowest level.

## How the levels merge

10. Levels merge from the lowest to the highest, so the file nearest the starting directory wins.
11. Where a key holds a table at both levels, the two tables merge key by key under these same rules.
12. Any other value at a higher level replaces the value below it whole. An array replaces an array and is never
    concatenated. A table replaces a scalar, and a scalar replaces a table.
13. A higher level cannot remove a key, since TOML has no null. It can set a different value, such as `false` or `""`.

```toml
# ~/.toolfile
internal_issue_tracker = "gh://example/notes"

[dialogue]
decisions = true
comms = "efficient"
```

```toml
# ~/code/project/docs/.toolfile
[dialogue]
decisions = false
```

In `~/code/project/docs`, a reader returns:

```toml
internal_issue_tracker = "gh://example/notes"

[dialogue]
decisions = false
comms = "efficient"
```

## Keys

14. Each tool reads the table named after it, such as `[dialogue]` or `[tasks]`. The tool defines the keys inside its
    table, so a new tool or a new key needs no change to this specification.
15. A reader MUST return every key it parsed, including keys that no tool knows. Checking a tool's table, and naming a
    key the tool does not know, is the tool's job.
16. A top-level key that does not name a tool is shared by every tool. Only this specification adds one.

### `issue_tracker`

17. The tracker where tools file issues by default, as a tracker URI. It belongs to a repository, so a reader MUST
    ignore it in the user file. A tool SHOULD warn when the user file sets it, and suggest `internal_issue_tracker`. The
    merged result does not hold the ignored key, so a tool that warns parses the user file on its own.
18. When it is unset, a tool files in `internal_issue_tracker` when that is set, and otherwise in the tracker of the
    repository's `origin` remote, where there is one. A reader computes neither value.

### `internal_issue_tracker`

19. The tracker where a tool files an issue that the user asked to keep internal, as a tracker URI. The user file sets
    the user's own default, and a repository file MAY set one that its team can read.
20. It is never implied. When it is unset, a tool asked to file an internal issue MUST say so and stop. A tool MUST NOT
    file an internal issue in `issue_tracker`.

### Tracker URIs

21. `gh://<owner>/<repo>` names the issues of a repository on github.com.
22. `glab://<namespace>/<project>` names the issues of a project on gitlab.com. The namespace MAY hold subgroups, as in
    `glab://group/subgroup/project`.
23. A tool MUST refuse a scheme it does not support, and name the scheme.
