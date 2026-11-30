using System.Text.Json;
using System.Text.Json.Nodes;
using Xunit;

namespace Toolfile.Tests;

public class CasesTest
{
    public static TheoryData<string> Names()
    {
        var data = new TheoryData<string>();
        foreach (var each in Cases()) data.Add(each!["name"]!.GetValue<string>());
        return data;
    }

    private static JsonArray Cases() =>
        JsonNode.Parse(File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "cases.json")))!.AsArray();

    [Theory]
    [MemberData(nameof(Names))]
    public void Case(string name)
    {
        var each = Cases().First(node => node!["name"]!.GetValue<string>() == name)!;
        var root = Directory.CreateTempSubdirectory("toolfile-").FullName;
        try
        {
            foreach (var (file, text) in each["files"]!.AsObject())
            {
                var path = Path.Combine(root, file);
                Directory.CreateDirectory(Path.GetDirectoryName(path)!);
                File.WriteAllText(path, text!.GetValue<string>());
            }
            var home = Path.Combine(root, "home");
            var dir = Path.Combine(root, each["dir"]!.GetValue<string>());
            Directory.CreateDirectory(home);
            Directory.CreateDirectory(dir);
            if (each["error"] is not null)
            {
                Assert.Throws<ToolfileException>(() => Toolfile.Load(dir, home));
                return;
            }
            var read = JsonNode.Parse(JsonSerializer.Serialize(Toolfile.Load(dir, home)));
            Assert.True(JsonNode.DeepEquals(read, each["expected"]), $"read {read?.ToJsonString()}");
        }
        finally
        {
            Directory.Delete(root, recursive: true);
        }
    }
}
