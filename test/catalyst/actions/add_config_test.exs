defmodule Catalyst.Actions.AddConfigTest do
  use Catalyst.TestSupport.ProjectCase, async: true

  alias Catalyst.Actions.Executor
  alias Catalyst.Actions

  @moduletag setup_project: true

  test "AddConfig action tuple exposes expected keys" do
    {mod, opts} =
      {Actions.AddConfig,
       app: :my_app, module: MyApp.Repo, opts: [url: "ecto://localhost/my_app"]}

    expected_keys = [:app, :module, :opts] |> Enum.sort()
    actual_keys = opts |> Keyword.keys() |> Enum.sort()

    assert mod == Actions.AddConfig
    assert actual_keys == expected_keys
  end

  test "AddConfig action can be represented as tuple" do
    {mod, opts} =
      {Actions.AddConfig,
       app: :my_app, module: MyApp.Repo, opts: [url: "ecto://localhost/my_app"]}

    assert mod == Actions.AddConfig
    assert Keyword.fetch!(opts, :app) == :my_app
    assert Keyword.fetch!(opts, :module) == MyApp.Repo
    assert Keyword.fetch!(opts, :opts) == [url: "ecto://localhost/my_app"]
  end

  @tag :capture_log
  test "AddConfig preserves a trailing newline", %{app_path: app_path} do
    execution = test_execution(app_path, otp_app: :my_app)

    Executor.run(
      {Actions.AddConfig, app: :my_app, opts: [feature_enabled: true]},
      execution
    )

    config_source = File.read!(Path.join([app_path, "config", "config.exs"]))

    assert config_source =~ "config :my_app, feature_enabled: true"
    assert String.ends_with?(config_source, "\n")
  end
end
