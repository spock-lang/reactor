defmodule Reactor.Executor.StepRunnerUndoRaiseRegressionTest do
  use ExUnit.Case, async: true

  defmodule UndoStep do
    use Reactor.Step
    @impl true
    def run(_args, _ctx, opts) do
      if opts[:fail], do: {:error, :trigger_undo}, else: {:ok, opts[:name]}
    end

    @impl true
    def undo(_val, _args, ctx, opts) do
      send(ctx.test_pid, {:undone, opts[:name]})
      if opts[:raise_undo], do: raise("undo boom")
      :ok
    end
  end

  test "an exception raised in undo/4 is wrapped in UndoStepError and still unwinds remaining steps" do
    r = Reactor.Builder.new()
    {:ok, r} = Reactor.Builder.add_step(r, :s1, {UndoStep, name: :s1}, [], async?: false)
    {:ok, r} = Reactor.Builder.add_step(r, :s2, {UndoStep, name: :s2, raise_undo: true}, [Reactor.Argument.from_result(:a, :s1)], async?: false)
    {:ok, r} = Reactor.Builder.add_step(r, :s3, {UndoStep, name: :s3, fail: true}, [Reactor.Argument.from_result(:b, :s2)], async?: false)
    {:ok, r} = Reactor.Builder.return(r, :s3)

    assert {:error, error} = Reactor.run(r, %{}, %{test_pid: self()}, async?: false)
    assert Enum.any?(error.errors, &match?(%Reactor.Error.Invalid.UndoStepError{}, &1))
    assert_received {:undone, :s2}
    assert_received {:undone, :s1}
  end
end
