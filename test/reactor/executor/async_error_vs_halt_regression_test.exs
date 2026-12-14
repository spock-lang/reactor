defmodule Reactor.Executor.AsyncErrorVsHaltRegressionTest do
  use ExUnit.Case, async: true

  defmodule StepMod do
    use Reactor.Step
    @impl true
    def run(_args, ctx, opts) do
      if opts[:barrier] do
        send(ctx.test_pid, {:ready, opts[:name], self()})
        receive do :go -> :ok end
      end
      opts[:result]
    end

    @impl true
    def undo(_val, _args, ctx, opts) do
      send(ctx.test_pid, {:undone, opts[:name]})
      :ok
    end
  end

  test "concurrent async error and halt must undo and return error, never swallow error as :halted" do
    parent = self()
    r = Reactor.Builder.new()
    {:ok, r} = Reactor.Builder.add_step(r, :s0, {StepMod, name: :s0, result: {:ok, :committed}}, [], async?: false)
    {:ok, r} = Reactor.Builder.add_step(r, :s_err, {StepMod, name: :s_err, barrier: true, result: {:error, :boom}}, [Reactor.Argument.from_result(:a, :s0)], async?: true)
    {:ok, r} = Reactor.Builder.add_step(r, :s_halt, {StepMod, name: :s_halt, barrier: true, result: {:halt, :paused}}, [Reactor.Argument.from_result(:a, :s0)], async?: true)
    {:ok, r} = Reactor.Builder.add_step(r, :final, {StepMod, name: :final, result: {:ok, :done}}, [Reactor.Argument.from_result(:x, :s_err), Reactor.Argument.from_result(:y, :s_halt)], async?: false)
    {:ok, r} = Reactor.Builder.return(r, :final)

    task = Task.async(fn -> Reactor.run(r, %{}, %{test_pid: parent}, async?: true, max_concurrency: 4) end)
    assert_receive {:ready, :s_err, p1}, 1_000
    assert_receive {:ready, :s_halt, p2}, 1_000
    send(p1, :go)
    send(p2, :go)

    assert {:error, _} = Task.await(task, 5_000)
    assert_receive {:undone, :s0}, 1_000
  end
end
