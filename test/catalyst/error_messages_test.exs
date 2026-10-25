defmodule Catalyst.ErrorMessagesTest do
  use ExUnit.Case, async: true

  alias Catalyst.ErrorMessages

  test "formats unsupported plugin modes" do
    assert ErrorMessages.message(:unsupported_mode, %{
             plugin: MyApp.NewProjectPlugin,
             mode: :existing,
             allowed_modes: [:new]
           }) == "MyApp.NewProjectPlugin only supports mode :new, got: :existing"
  end
end
