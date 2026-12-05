defmodule Toolfile do
  @moduledoc """
  Reads the .toolfile settings that apply to a directory, as SPEC.md in
  https://github.com/toolfile/toolfile defines them.
  """

  @file_name ".toolfile"

  defmodule Error do
    @moduledoc "A toolfile that could not be parsed, or that holds a value SPEC.md refuses."
    defexception [:message]
  end

  @doc """
  The settings for `dir`: every .toolfile from `dir` up to the home directory
  (or the root), over ~/.toolfile, merged so that the nearest file wins.
  """
  @spec load(Path.t()) :: map()
  def load(dir \\ File.cwd!()) do
    home = real(System.get_env("HOME") || System.user_home())

    dirs =
      walk(real(dir) || raise(File.Error, reason: :enoent, action: "read", path: dir), home, [])

    files =
      if(home, do: [Path.join(home, @file_name)], else: []) ++
        Enum.map(dirs, &Path.join(&1, @file_name))

    files
    |> Enum.with_index()
    |> Enum.reduce(%{}, fn {file, index}, merged ->
      if File.regular?(file) do
        table = parse(file)
        # SPEC.md rule 17: issue_tracker belongs to a repository
        table = if home && index == 0, do: Map.delete(table, "issue_tracker"), else: table
        merge(merged, table)
      else
        merged
      end
    end)
  end

  # Directories from the root down to dir, stopping below home.
  defp walk(current, home, acc) when current == home, do: acc

  defp walk(current, home, acc) do
    parent = Path.dirname(current)
    if parent == current, do: [current | acc], else: walk(parent, home, [current | acc])
  end

  defp real(nil), do: nil

  defp real(path) do
    path = Path.expand(path)

    if File.exists?(path) do
      path |> Path.split() |> Enum.reduce(&resolve(Path.join(&2, &1))) |> resolve()
    end
  end

  defp resolve(path) do
    case :file.read_link_all(path) do
      {:ok, target} -> resolve(Path.expand(to_string(target), Path.dirname(path)))
      _ -> path
    end
  end

  defp parse(file) do
    case Toml.decode_file(file) do
      {:ok, table} -> check(table, file)
      {:error, {:invalid_toml, reason}} -> raise Error, "#{file}: #{reason}"
      {:error, reason} -> raise Error, "#{file}: #{inspect(reason)}"
    end
  end

  defp check(value, file) when is_map(value) and not is_struct(value) do
    Enum.each(value, fn {_key, each} -> check(each, file) end)
    value
  end

  defp check(value, file) when is_list(value), do: Enum.each(value, &check(&1, file))

  defp check(value, _file) when is_binary(value) or is_integer(value) or is_boolean(value),
    do: value

  defp check(value, file),
    do: raise(Error, "#{file}: the value #{inspect(value)} is not allowed; use a string")

  defp merge(base, over) do
    Map.merge(base, over, fn _key, below, above ->
      if is_map(below) and is_map(above), do: merge(below, above), else: above
    end)
  end
end
