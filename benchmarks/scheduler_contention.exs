# Compares small-input compression on a normal scheduler vs. a dirty CPU scheduler,
# both on an idle VM and while the dirty CPU schedulers are kept busy by other work
# (here: compressing large binaries, but any dirty CPU NIF has the same effect).
#
#     mix run benchmarks/scheduler_contention.exs

small_input = :crypto.strong_rand_bytes(100) <> :binary.copy(<<0>>, 200)
large_input = :crypto.strong_rand_bytes(1024 * 1024)
callers = System.schedulers_online()
calls_per_caller = 2_000

measure = fn fun ->
  {elapsed_us, latencies} =
    :timer.tc(fn ->
      1..callers
      |> Task.async_stream(
        fn _ ->
          for _ <- 1..calls_per_caller do
            {us, _} = :timer.tc(fn -> fun.(small_input) end)
            us
          end
        end,
        timeout: :infinity,
        max_concurrency: callers
      )
      |> Enum.flat_map(fn {:ok, latencies} -> latencies end)
    end)

  sorted = Enum.sort(latencies)
  count = length(sorted)
  percentile = fn p -> Enum.at(sorted, min(count - 1, trunc(count * p))) end

  :io.format("  mean ~8.1f us   p50 ~6B us   p99 ~7B us   ~10B calls/s~n", [
    Enum.sum(sorted) / count,
    percentile.(0.5),
    percentile.(0.99),
    trunc(count / (elapsed_us / 1_000_000))
  ])
end

run = fn label ->
  IO.puts("  #{label}")
  # compress/1 runs small binaries on a normal scheduler and iodata that is not a
  # binary on a dirty CPU scheduler.
  IO.write("    dirty CPU scheduler")
  measure.(&NimbleLZ4.compress([&1]))
  IO.write("    normal scheduler   ")
  measure.(&NimbleLZ4.compress/1)
end

IO.puts(
  "#{callers} callers x #{calls_per_caller} calls, #{byte_size(small_input)}-byte input, " <>
    "#{System.schedulers_online()} schedulers, #{:erlang.system_info(:dirty_cpu_schedulers_online)} dirty CPU schedulers"
)

run.("idle VM")

background =
  for _ <- 1..:erlang.system_info(:dirty_cpu_schedulers_online) do
    spawn(fn -> Stream.repeatedly(fn -> NimbleLZ4.compress(large_input) end) |> Stream.run() end)
  end

Process.sleep(500)
run.("dirty CPU schedulers busy")
Enum.each(background, &Process.exit(&1, :kill))
