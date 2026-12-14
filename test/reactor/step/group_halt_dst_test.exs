defmodule Reactor.Step.GroupHaltDstTest do
  use ExUnit.Case, async: true
  alias Reactor.Builder

  defmodule HaltStep do
    use Reactor.Step
    def run(_args, _ctx, _opts), do: {:halt, :paused}
  end

  test "Reactor.Step.Group propagates halt instead of crashing with WithClauseError" do
    {:ok, hstep} = Builder.new_step(:h, HaltStep, [], max_retries: 0)
    reactor =
      Builder.new()
      |> Builder.add_step!(:g, {Reactor.Step.Group, before: fn a, c, s -> {:ok, a, c, s} end, after: fn r -> {:ok, r} end, steps: [hstep], allow_async?: false}, [], max_retries: 0)
      |> Builder.return!(:g)

    assert {:halted, %Reactor{state: :halted}} = Reactor.run(reactor, %{}, %{}, async?: false)
  end
end
