defmodule Catalyst.CLI.PluginRuntimeTest do
  use ExUnit.Case, async: true

  alias Catalyst.CLI.PluginRuntime

  defmodule CustomPlugin do
    use Catalyst.Plugin

    @impl true
    def run(_execution, _opts), do: []
  end

  @registry %{
    "schema_version" => 1,
    "package" => "catalyst_plugins",
    "requirement" => "1.0.0-beta.0",
    "plugins" => %{
      "Credo" => "Catalyst.Plugins.Credo",
      "Sobelow" => "Catalyst.Plugins.Sobelow"
    }
  }

  test "resolves unloaded plugin modules to package dependencies" do
    dependencies =
      PluginRuntime.dependencies(
        [Catalyst.Plugins.Credo, {Catalyst.Plugins.Sobelow, strict: true}],
        registries: [@registry]
      )

    assert dependencies == [
             %PluginRuntime.Dependency{
               package: "catalyst_plugins",
               requirement: "1.0.0-beta.0"
             }
           ]
  end

  test "does not fetch packages for custom plugins already loaded by the config" do
    assert PluginRuntime.dependencies([CustomPlugin], registries: []) == []
  end

  test "uses a configured local package source instead of its registry requirement" do
    package_path = Path.join(System.tmp_dir!(), "catalyst-plugins-local")

    assert PluginRuntime.dependencies([Catalyst.Plugins.Credo],
             registries: [@registry],
             sources: [catalyst_plugins: [path: package_path]]
           ) == [
             %PluginRuntime.Dependency{
               package: "catalyst_plugins",
               requirement: "1.0.0-beta.0",
               source: [path: package_path]
             }
           ]
  end

  test "temporary runtime uses a configured Catalyst source" do
    catalyst_path = Path.join(System.tmp_dir!(), "catalyst-local")

    assert PluginRuntime.runtime_dependencies([],
             sources: [catalyst: [path: catalyst_path]]
           ) == [
             %PluginRuntime.Dependency{
               package: "catalyst",
               requirement: Mix.Project.config()[:version],
               source: [path: catalyst_path]
             }
           ]
  end
end
