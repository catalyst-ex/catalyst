defmodule Catalyst.Execution do
  @moduledoc false

  alias Catalyst.Errors.ExecutionError
  alias Catalyst.Errors.PluginError

  defstruct [
    :config,
    plugin_runs: [],
    action_executions: []
  ]

  def new(opts \\ [])
  def new(opts) when is_list(opts), do: opts |> Enum.into(%{}) |> new()

  def new(%{} = attrs) do
    %__MODULE__{
      config: Map.get(attrs, :config),
      plugin_runs: Map.get(attrs, :plugin_runs, []),
      action_executions: Map.get(attrs, :action_executions, [])
    }
  end

  def from_config(config) do
    new(%{
      config: config,
      plugin_runs: [],
      action_executions: []
    })
  end

  def record_plugin_run(%__MODULE__{} = execution, run) when is_map(run) do
    %{execution | plugin_runs: execution.plugin_runs ++ [run]}
  end

  def record_action_execution(%__MODULE__{} = execution, action_execution) do
    %{execution | action_executions: execution.action_executions ++ [action_execution]}
  end

  def mode(%__MODULE__{} = execution), do: fetch!(execution, [:mode], :missing_mode)

  def app_path(%__MODULE__{} = execution), do: fetch!(execution, [:app, :path], :missing_app_path)

  def app_name(%__MODULE__{} = execution), do: fetch!(execution, [:app, :name], :missing_app_name)

  @doc """
  Returns the application module as an atom.

      Execution.app_module(execution)
      #=> MyApp
  """
  def app_module(%__MODULE__{} = execution) do
    execution
    |> fetch!([:app, :module], :missing_app_module)
    |> then(fn
      module when is_atom(module) -> module
      module when is_binary(module) -> Module.concat([module])
    end)
  end

  @doc """
  Returns the application module name as a string.

      Execution.app_module_name(execution)
      #=> "MyApp"
  """
  def app_module_name(%__MODULE__{} = execution) do
    execution
    |> app_module()
    |> Module.split()
    |> Enum.join(".")
  end

  def otp_app(%__MODULE__{} = execution) do
    case fetch!(execution, [:app, :otp_app], :missing_otp_app) do
      otp_app when is_atom(otp_app) and not is_nil(otp_app) -> otp_app
      _ -> nil
    end
  end

  @doc """
  Ensures the execution mode is supported by a plugin.

  Accepts one mode or a list of modes and returns `:ok` when the current mode
  is allowed. Otherwise, it raises `Catalyst.Errors.PluginError` with the
  plugin, execution mode, and allowed modes in its context.

      Execution.ensure_mode!(execution, :new, __MODULE__)
      Execution.ensure_mode!(execution, [:new, :existing], __MODULE__)
  """
  def ensure_mode!(%__MODULE__{} = execution, allowed_mode, plugin) when is_atom(allowed_mode) do
    ensure_mode!(execution, [allowed_mode], plugin)
  end

  def ensure_mode!(%__MODULE__{} = execution, allowed_modes, plugin)
      when is_list(allowed_modes) do
    mode = mode(execution)

    if mode in allowed_modes do
      :ok
    else
      raise PluginError.exception(
              reason: :unsupported_mode,
              context: %{
                plugin: plugin,
                mode: mode,
                allowed_modes: allowed_modes
              }
            )
    end
  end

  def app_root(%__MODULE__{} = execution) do
    Path.expand(app_path(execution) || ".")
  end

  @doc """
  Resolves a path relative to the application's root.

  Pass simple relative paths directly as strings:

      Execution.resolve_path(execution, "config/runtime.exs")

  Interpolated paths can also be passed directly:

      Execution.resolve_path(execution, "lib/\#{module_path}.ex")

  Pass a list when composing genuinely separate path segments:

      Execution.resolve_path(execution, ["lib", module_path, file_name])

  Absolute paths are returned unchanged.
  """
  def resolve_path(%__MODULE__{} = execution, path) when is_list(path) do
    resolve_path(execution, Path.join(path))
  end

  def resolve_path(%__MODULE__{} = execution, path) when is_binary(path) do
    if Path.type(path) == :absolute do
      path
    else
      Path.join(app_root(execution), path)
    end
  end

  def mix_file(%__MODULE__{} = execution), do: resolve_path(execution, "mix.exs")

  def config_file(%__MODULE__{} = execution, file_name),
    do: resolve_path(execution, ["config", file_name])

  defp fetch!(%__MODULE__{config: nil}, _path, _reason) do
    raise ExecutionError,
      reason: :missing_execution_config,
      context: %{}
  end

  defp fetch!(%__MODULE__{config: config}, path, reason) do
    value =
      Enum.reduce_while(path, config, fn key, current ->
        if is_map(current) do
          case Map.fetch(current, key) do
            {:ok, next} -> {:cont, next}
            :error -> {:halt, :missing}
          end
        else
          {:halt, :missing}
        end
      end)

    case value do
      :missing ->
        raise ExecutionError,
          reason: reason,
          context: %{path: path}

      nil ->
        raise ExecutionError,
          reason: reason,
          context: %{path: path}

      resolved ->
        resolved
    end
  end
end
