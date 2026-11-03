defmodule Catalyst.Plugin do
  alias Catalyst.Execution
  alias Catalyst.ValidationAction

  @callback init(opts :: keyword(), config :: map()) :: {:ok, keyword()} | {:error, term()}
  @callback name() :: atom() | String.t()
  @callback opts_schema() :: keyword()
  @callback run(execution :: %Execution{}, opts :: keyword()) :: [Catalyst.Actions.t()]
  @callback post_validate(execution :: %Execution{}, opts :: keyword()) :: [ValidationAction.t()]
  @optional_callbacks name: 0

  defmacro __using__(_) do
    quote do
      @behaviour Catalyst.Plugin
      # Allows generic usage of Action modules
      alias Catalyst.Actions
      require Catalyst.Execution

      def init(opts, _), do: {:ok, opts}
      def opts_schema, do: []
      def post_validate(_execution, _opts), do: []
      defoverridable init: 2, opts_schema: 0, post_validate: 2
    end
  end
end
