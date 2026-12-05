defmodule ToolfileTest do
  use ExUnit.Case

  @cases "../../../tests/cases.json" |> Path.expand(__DIR__) |> File.read!() |> JSON.decode!()

  for each <- @cases do
    @each each
    test @each["name"] do
      root = Path.join(System.tmp_dir!(), "toolfile-#{System.unique_integer([:positive])}")
      File.mkdir_p!(root)
      home = System.get_env("HOME")

      try do
        for {name, text} <- @each["files"] do
          File.mkdir_p!(Path.dirname(Path.join(root, name)))
          File.write!(Path.join(root, name), text)
        end

        File.mkdir_p!(Path.join(root, "home"))
        File.mkdir_p!(Path.join(root, @each["dir"]))
        System.put_env("HOME", Path.join(root, "home"))
        dir = Path.join(root, @each["dir"])

        if @each["error"] do
          assert_raise Toolfile.Error, fn -> Toolfile.load(dir) end
        else
          assert Toolfile.load(dir) == @each["expected"]
        end
      after
        System.put_env("HOME", home)
        File.rm_rf!(root)
      end
    end
  end
end
