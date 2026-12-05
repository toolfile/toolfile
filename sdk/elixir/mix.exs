defmodule Toolfile.MixProject do
  use Mix.Project

  # make publish-hex sets the version from VERSION in a copy of this directory.
  def project do
    [
      app: :toolfile,
      version: "0.0.0",
      elixir: "~> 1.15",
      description:
        "Reads the .toolfile settings for a directory, merged so that the nearest file wins.",
      package: [
        licenses: ["Apache-2.0"],
        links: %{"GitHub" => "https://github.com/toolfile/toolfile"},
        files: ["lib", "mix.exs", "README.md", "LICENSE"]
      ],
      deps: [{:toml, "~> 0.7"}]
    ]
  end
end
