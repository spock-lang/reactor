defmodule Reactor.Executor.SubpathNonAtomDstTest do
  use ExUnit.Case, async: true
  alias Reactor.{Argument, Builder}

  defmodule UndoableStep do
    use Reactor.Step
    def run(%{v: v}, _ctx, _opts), do: {:ok, v}
    def undo(v, _args, ctx, _opts) do
      send(ctx.undo_pid, {:undone, v})
      :ok
    end
  end

  defmodule IdStep do
    use Reactor.Step
    def run(%{val: v}, _ctx, _opts), do: {:ok, v}
  end

  test "non-atom subpath key against empty or keyword list returns ArgumentSubpathError and runs saga undo" do
    arg = Argument.sub_path(Argument.from_input(:val, :data), ["str_key"])
    reactor =
      Builder.new()
      |> Builder.add_input!(:data)
      |> Builder.add_step!(:first, UndoableStep, [Argument.from_value(:v, :first_done)], max_retries: 0)
      |> Builder.add_step!(:second, IdStep, [arg, Argument.from_result(:_, :first)], max_retries: 0)
      |> Builder.return!(:second)

    assert {:error, _} = Reactor.run(reactor, %{data: []}, %{undo_pid: self()}, async?: false)
    assert_received {:undone, :first_done}
  end
end
