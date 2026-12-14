defmodule Reactor.Executor.MiddlewareInitPoolLeakDstTest do
  use ExUnit.Case, async: false
  alias Reactor.{Argument, Builder}

  defmodule FailInitMiddleware do
    use Reactor.Middleware
    def init(_ctx), do: {:error, :middleware_init_failed}
  end

  defmodule IdStep do
    use Reactor.Step
    def run(%{val: v}, _ctx, _opts), do: {:ok, v}
  end

  test "middleware init/1 error releases allocated ConcurrencyTracker pool" do
    reactor =
      Builder.new()
      |> Builder.add_middleware!(FailInitMiddleware)
      |> Builder.add_step!(:s, IdStep, [Argument.from_value(:val, 1)], max_retries: 0)
      |> Builder.return!(:s)

    before_size = :ets.info(Reactor.Executor.ConcurrencyTracker, :size)
    for _ <- 1..5 do
      assert {:error, :middleware_init_failed} = Reactor.run(reactor, %{}, %{})
    end
    after_size = :ets.info(Reactor.Executor.ConcurrencyTracker, :size)
    assert after_size <= before_size
  end
end
