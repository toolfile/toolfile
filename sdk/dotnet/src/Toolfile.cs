// Reads the .toolfile settings that apply to a directory, as SPEC.md in
// https://github.com/toolfile/toolfile defines them.

using Tomlyn;
using Tomlyn.Model;

namespace Toolfile;

/// <summary>A toolfile that could not be parsed, or that holds a value SPEC.md refuses.</summary>
public sealed class ToolfileException(string message, Exception? inner = null) : Exception(message, inner);

public static class Toolfile
{
    public const string File = ".toolfile";

    /// <summary>
    /// The settings for <paramref name="dir"/>: every .toolfile from it up to the home directory
    /// (or the root), over ~/.toolfile, merged so that the nearest file wins.
    /// </summary>
    public static Dictionary<string, object?> Load(string? dir = null) =>
        Load(dir ?? Directory.GetCurrentDirectory(), Environment.GetFolderPath(Environment.SpecialFolder.UserProfile));

    // shortcut: paths are compared after GetFullPath, without resolving symbolic links; resolve them when a
    // caller reaches its home directory through a link.
    internal static Dictionary<string, object?> Load(string dir, string? home)
    {
        home = string.IsNullOrEmpty(home) || !Directory.Exists(home) ? null : Trim(Path.GetFullPath(home));
        var dirs = new List<string>();
        for (var current = Trim(Path.GetFullPath(dir)); current != home;)
        {
            dirs.Add(current);
            var parent = Path.GetDirectoryName(current);
            if (parent is null) break;
            current = parent;
        }
        var files = new List<string>();
        if (home is not null) files.Add(Path.Combine(home, File));
        dirs.Reverse();
        files.AddRange(dirs.Select(each => Path.Combine(each, File)));

        var merged = new Dictionary<string, object?>();
        for (var i = 0; i < files.Count; i++)
        {
            if (!System.IO.File.Exists(files[i])) continue;
            var table = Parse(files[i]);
            if (home is not null && i == 0) table.Remove("issue_tracker"); // SPEC.md rule 17: it belongs to a repository
            merged = Merge(merged, table);
        }
        return merged;
    }

    private static string Trim(string path) =>
        path.Length > Path.GetPathRoot(path)!.Length ? path.TrimEnd(Path.DirectorySeparatorChar) : path;

    private static Dictionary<string, object?> Parse(string file)
    {
        TomlTable table;
        try
        {
            var text = System.IO.File.ReadAllText(file);
            Tomlyn.Parsing.SyntaxParser.ParseStrict(text, file, validate: true); // the serializer alone accepts duplicate keys
            table = TomlSerializer.Deserialize<TomlTable>(text)!;
        }
        catch (TomlException error)
        {
            throw new ToolfileException($"{file}: {error.Message}", error);
        }
        return (Dictionary<string, object?>)Convert(table, file)!;
    }

    private static object? Convert(object? value, string file) => value switch
    {
        string or long or bool => value,
        TomlTable table => table.ToDictionary(pair => pair.Key, pair => Convert(pair.Value, file)),
        TomlTableArray tables => tables.Select(each => Convert(each, file)).ToList(),
        TomlArray array => array.Select(each => Convert(each, file)).ToList(),
        _ => throw new ToolfileException($"{file}: a {value?.GetType().Name} value is not allowed; use a string"),
    };

    private static Dictionary<string, object?> Merge(Dictionary<string, object?> below, Dictionary<string, object?> above)
    {
        var merged = new Dictionary<string, object?>(below);
        foreach (var (key, value) in above)
        {
            merged[key] = merged.TryGetValue(key, out var existing)
                && existing is Dictionary<string, object?> lower
                && value is Dictionary<string, object?> higher
                ? Merge(lower, higher)
                : value;
        }
        return merged;
    }
}
