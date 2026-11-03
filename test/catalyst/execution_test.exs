defmodule Catalyst.ExecutionTest do
  use ExUnit.Case, async: true

  alias Catalyst.Execution
  alias Catalyst.Errors.PluginError

  defmodule NewProjectPlugin do
    alias Catalyst.Execution

    def ensure_mode!(execution, allowed_modes) do
      Execution.ensure_mode!(execution, allowed_modes, __MODULE__)
    end
  end

  setup do
    execution = Execution.new(config: %{app: %{path: "tmp/example"}})
    %{execution: execution, app_root: Path.expand("tmp/example")}
  end

  test "resolves a relative path string from the application root", context do
    assert Execution.resolve_path(context.execution, "config/runtime.exs") ==
             Path.join(context.app_root, "config/runtime.exs")
  end

  test "resolves a list of path segments from the application root", context do
    assert Execution.resolve_path(context.execution, ["lib", "my_app", "worker.ex"]) ==
             Path.join([context.app_root, "lib", "my_app", "worker.ex"])
  end

  test "returns absolute paths unchanged", context do
    absolute_path = Path.expand("tmp/example/config/runtime.exs")

    assert Execution.resolve_path(context.execution, absolute_path) == absolute_path
    assert Execution.resolve_path(context.execution, [absolute_path]) == absolute_path
  end

  test "returns atom and name forms of a string application module" do
    execution = Execution.new(config: %{app: %{module: "Sruplex.CatalystPlugins"}})

    assert Execution.app_module(execution) == Sruplex.CatalystPlugins
    assert Execution.app_module_name(execution) == "Sruplex.CatalystPlugins"
  end

  test "returns atom and name forms of an atom application module" do
    execution = Execution.new(config: %{app: %{module: Sruplex.CatalystPlugins}})

    assert Execution.app_module(execution) == Sruplex.CatalystPlugins
    assert Execution.app_module_name(execution) == "Sruplex.CatalystPlugins"
  end

  test "allows one supported execution mode" do
    execution = Execution.new(config: %{mode: :new})

    assert :ok = NewProjectPlugin.ensure_mode!(execution, :new)
  end

  test "allows any mode in a list" do
    execution = Execution.new(config: %{mode: :existing})

    assert :ok = NewProjectPlugin.ensure_mode!(execution, [:new, :existing])
  end

  test "raises a plugin error for an unsupported mode" do
    execution = Execution.new(config: %{mode: :existing})

    error =
      assert_raise PluginError, fn ->
        NewProjectPlugin.ensure_mode!(execution, :new)
      end

    assert error.reason == :unsupported_mode

    assert error.context == %{
             plugin: NewProjectPlugin,
             mode: :existing,
             allowed_modes: [:new]
           }
  end
end
