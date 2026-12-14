defmodule Reactor.Executor.AsyncStartStepsErrorRegressionTest do
  use ExUnit.Case, async: true

  alias Reactor.Executor.{Async, ConcurrencyTracker, State}

  defmodule OkStep do
    use Reactor.Step
    @impl true
    def run(_args, _ctx, _opts), do: {:ok, :ok}
  end

  test "start_steps/4 returns {:error, reason} and releases acquired concurrency slots when supervisor fails" do
    r = Reactor.Builder.new()
    {:ok, r} = Reactor.Builder.add_step(r, :a1, OkStep, [], async?: true)
    {:ok, r} = Reactor.Builder.return(r, :a1)
    {:ok, r} = Reactor.Planner.plan(r)

    key = ConcurrencyTracker.allocate_pool(2)
    state = %State{concurrency_key: key, pool_owner: true, max_concurrency: 2}
    step = Enum.find(Multigraph.vertices(r.plan), &is_struct(&1, Reactor.Step))

    assert {:error, _reason} = Async.start_steps(r, state, [step], :nonexistent_supervisor_for_test)
    assert {:ok, 2, 2} = ConcurrencyTracker.status(key)
    :ok = ConcurrencyTracker.release_pool(key)
  end
end
