defmodule Reactor.Executor.ConcurrencyTrackerMonitorLeakRegressionTest do
  use ExUnit.Case, async: false

  alias Reactor.Executor.ConcurrencyTracker

  test "release_pool/1 demonitors the pool owner instead of permanently leaking monitors" do
    tracker = Process.whereis(ConcurrencyTracker)
    _ = :sys.get_state(tracker)
    {:monitors, before_monitors} = Process.info(tracker, :monitors)

    for _ <- 1..25 do
      key = ConcurrencyTracker.allocate_pool(4)
      assert :ok = ConcurrencyTracker.release_pool(key)
    end

    _ = :sys.get_state(tracker)
    {:monitors, after_monitors} = Process.info(tracker, :monitors)
    assert length(after_monitors) == length(before_monitors)
  end
end
