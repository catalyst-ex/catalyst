defmodule Catalyst.Actions.AddConfig do
  use Catalyst.Action
  require Logger

  alias Catalyst.Errors.ActionError
  alias Catalyst.Execution

  @impl true
  def run(action, execution \\ Execution.new()) when is_list(action) do
    file_name = Keyword.get(action, :config_file) || "config.exs"
    path = Execution.config_file(execution, file_name)
    app = Keyword.get(action, :app) || Execution.otp_app(execution)
    mod = Keyword.get(action, :module)
    opts = Keyword.fetch!(action, :opts)

    Logger.info("Configuring: #{inspect(app)} #{if mod, do: inspect(mod)}")

    unless File.exists?(path) do
      raise ActionError,
        reason: :file_not_found,
        context: %{path: path}
    end

    source = File.read!(path)
    zipper = source |> Sourceror.parse_string!() |> Sourceror.Zipper.zip()

    if config_exists?(zipper, app, mod) do
      Logger.info("   ↳ Config already exists, skipping.")
    else
      new_ast = build_config_ast(app, mod, opts)

      new_zipper =
        case find_import_config(zipper) do
          nil -> append_top_level(zipper, new_ast)
          import_zipper -> Sourceror.Zipper.insert_left(import_zipper, new_ast)
        end

      new_source = new_zipper |> Sourceror.Zipper.root() |> Sourceror.to_string()
      File.write!(path, [Code.format_string!(new_source), "\n"])
    end
  end

  defp config_exists?(zipper, app, mod) do
    found =
      Sourceror.Zipper.find(zipper, fn
        {:config, _, [^app, ^mod, _]} -> true
        {:config, _, [^app, _]} when is_nil(mod) -> true
        _ -> false
      end)

    found != nil
  end

  defp find_import_config(zipper) do
    Sourceror.Zipper.find(zipper, fn
      {:import_config, _, _} -> true
      _ -> false
    end)
  end

  defp append_top_level(zipper, new_ast) do
    case Sourceror.Zipper.node(zipper) do
      {:__block__, _, _} -> Sourceror.Zipper.append_child(zipper, new_ast)
      node -> Sourceror.Zipper.replace(zipper, {:__block__, [], [node, new_ast]})
    end
  end

  defp build_config_ast(app, nil, opts) do
    quote do
      config unquote(app), unquote(opts)
    end
  end

  defp build_config_ast(app, mod, opts) do
    quote do
      config unquote(app), unquote(mod), unquote(opts)
    end
  end
end
