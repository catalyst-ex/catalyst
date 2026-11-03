defmodule Mix.Tasks.Catalyst.Registry do
  use Mix.Task

  @shortdoc "Generates a Catalyst plugin registry"

  @impl true
  def run(args) do
    {opts, files, invalid} = OptionParser.parse(args, strict: [out: :string, check: :boolean])

    if invalid != [] do
      Mix.raise("Invalid options: #{inspect(invalid)}")
    end

    if files == [] do
      Mix.raise("Usage: mix catalyst.registry [--out registry.json] <plugin-file> [...]")
    end

    out_path = Keyword.get(opts, :out, "registry.json")
    registry = files |> expand_files() |> build_registry()

    if Keyword.get(opts, :check, false) do
      check_registry!(out_path, registry)
    else
      out_path
      |> Path.dirname()
      |> File.mkdir_p!()

      File.write!(out_path, JSON.encode!(registry))
      Mix.shell().info("Generated Catalyst registry: #{out_path}")
    end
  end

  defp check_registry!(out_path, registry) do
    unless File.exists?(out_path) do
      Mix.raise("Registry is not up to date: #{out_path} does not exist")
    end

    current_registry =
      out_path
      |> File.read!()
      |> JSON.decode!()

    generated_registry =
      registry
      |> JSON.encode!()
      |> JSON.decode!()

    if current_registry == generated_registry do
      Mix.shell().info("Catalyst registry is up to date: #{out_path}")
    else
      Mix.raise("Registry is not up to date: #{out_path}")
    end
  end

  defp build_registry(files) do
    project = Mix.Project.config()

    %{
      schema_version: 1,
      package: project |> Keyword.fetch!(:app) |> Atom.to_string(),
      requirement: Keyword.fetch!(project, :version),
      plugins:
        files
        |> Enum.flat_map(&plugins_from_file!/1)
        |> Enum.sort_by(fn {name, _module} -> name end)
        |> Map.new(fn {name, module} -> {name, inspect(module)} end)
    }
  end

  defp expand_files(files) do
    files
    |> Enum.flat_map(fn file ->
      case Path.wildcard(file) do
        [] -> [file]
        matches -> matches
      end
    end)
    |> Enum.uniq()
  end

  defp plugins_from_file!(file) do
    unless File.exists?(file) do
      Mix.raise("Plugin file not found: #{file}")
    end

    plugins =
      file
      |> Code.compile_file()
      |> Enum.map(fn {module, _bytecode} -> module end)
      |> Enum.filter(&plugin?/1)
      |> Enum.map(&{plugin_name(&1), &1})

    if plugins == [] do
      Mix.raise("Expected #{file} to define at least one Catalyst plugin")
    end

    plugins
  end

  defp plugin?(module) do
    module.module_info(:attributes)
    |> Keyword.get_values(:behaviour)
    |> List.flatten()
    |> Enum.member?(Catalyst.Plugin)
  end

  defp plugin_name(module) do
    if function_exported?(module, :name, 0) do
      module.name()
      |> normalize_declared_name!(module)
    else
      module
      |> Module.split()
      |> List.last()
    end
  end

  defp normalize_declared_name!(name, _module) when is_atom(name), do: Atom.to_string(name)
  defp normalize_declared_name!(name, _module) when is_binary(name), do: name

  defp normalize_declared_name!(name, module) do
    Mix.raise("#{inspect(module)}.name/0 must return an atom or string, got: #{inspect(name)}")
  end
end
