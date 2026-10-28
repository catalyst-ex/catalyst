defmodule Catalyst.Actions.PatchFileTest do
  use Catalyst.TestSupport.ProjectCase, async: true

  alias Catalyst.Actions.PatchFile

  @moduletag setup_project: true
  @tag :capture_log

  test "replaces and appends function keyword entries", %{app_path: app_path} do
    execution = test_execution(app_path)

    PatchFile.run(
      [
        target: {:keyword, :project, :version},
        content: {:__block__, [], ["2.0.0"]}
      ],
      execution
    )

    PatchFile.run(
      [
        target: {:keyword, :project, :description},
        content: {:__block__, [], ["Project description"]}
      ],
      execution
    )

    mix_source = File.read!(Path.join(app_path, "mix.exs"))

    assert mix_source =~ ~s(version: "2.0.0")
    refute mix_source =~ ~s(version: "~> 0.1.0")
    assert mix_source =~ ~s(description: "Project description")
  end
end
