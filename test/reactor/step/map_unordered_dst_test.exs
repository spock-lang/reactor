defmodule Reactor.Step.MapUnorderedDstTest do
  use ExUnit.Case, async: true
  alias Reactor.{Argument, Builder}

  defmodule DoubleStep do
    use Reactor.Step
    def run(%{x: x}, _ctx, _opts), do: {:ok, x * 2}
  end

  test "Reactor.Step.Map succeeds with strict_ordering?: false on non-empty and empty inputs" do
    {:ok, inner} = Builder.new_step(:dbl, DoubleStep, [Argument.from_element(:x, :m)])
    reactor =
      Builder.new()
      |> Builder.add_input!(:items)
      |> Builder.add_step!(:m, {Reactor.Step.Map, state: :init, steps: [inner], return: :dbl, strict_ordering?: false}, [Argument.from_input(:source, :items)], max_retries: 0)
      |> Builder.return!(:m)

    assert {:ok, res} = Reactor.run(reactor, %{items: [1, 2, 3]}, %{}, async?: false)
    assert Enum.sort(res) == [2, 4, 6]
    assert {:ok, []} = Reactor.run(reactor, %{items: []}, %{}, async?: false)
  end
end
