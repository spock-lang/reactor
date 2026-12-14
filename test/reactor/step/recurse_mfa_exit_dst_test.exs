defmodule Reactor.Step.RecurseMfaExitDstTest do
  use ExUnit.Case, async: true
  alias Reactor.{Argument, Builder}

  defmodule IncReactor do
    use Reactor
    input :n
    step :inc do
      argument :n, input(:n)
      run fn %{n: n}, _ -> {:ok, %{n: n + 1}} end
    end
  end

  def done?(%{n: n}, limit), do: n >= limit

  test "Reactor.Step.Recurse invokes MFA exit_condition without crashing" do
    reactor =
      Builder.new()
      |> Builder.add_input!(:n)
      |> Builder.add_step!(:rec, {Reactor.Step.Recurse, state: :init, reactor: IncReactor, exit_condition: {__MODULE__, :done?, [2]}, max_iterations: 5}, [Argument.from_input(:n, :n)], max_retries: 0)
      |> Builder.return!(:rec)

    assert {:ok, %{n: 2}} = Reactor.run(reactor, %{n: 0}, %{}, async?: false)
  end
end
