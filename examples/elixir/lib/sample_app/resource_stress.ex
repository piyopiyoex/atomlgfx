# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.ResourceStress do
  @moduledoc false

  @churn_count 100
  @churn_target 90
  @reinit_every 10
  @probe_first_target 100
  @probe_count 16
  @probe_width 160
  @probe_height 120
  @result_hold_ms 8_000

  def run(handle) do
    heap_start = heap_snapshot()

    with :ok <- churn(handle, 1),
         heap_after_churn = heap_snapshot(),
         {:ok, targets, outcome} <- allocation_probe(handle),
         heap_after_probe = heap_snapshot(),
         :ok <- delete_targets(handle, targets),
         :ok <- recovery_probe(handle),
         heap_after_recovery = heap_snapshot() do
      pixel_bytes = length(targets) * @probe_width * @probe_height * 2
      Process.sleep(@result_hold_ms)

      IO.puts(
        "resource_stress ok churn=#{@churn_count} " <>
          "probe=#{length(targets)} sprites pixel_bytes=#{pixel_bytes} " <>
          "heap_start=#{inspect(heap_start)} " <>
          "heap_after_churn=#{inspect(heap_after_churn)} " <>
          "heap_after_probe=#{inspect(heap_after_probe)} " <>
          "heap_after_recovery=#{inspect(heap_after_recovery)} " <>
          "outcome=#{inspect(outcome)} recovery=ok"
      )

      :ok
    else
      {:error, reason} = error ->
        IO.puts("resource_stress failed: #{inspect(reason)}")
        error
    end
  end

  defp churn(_handle, cycle) when cycle > @churn_count, do: :ok

  defp churn(handle, cycle) do
    case AtomLGFX.create_sprite(handle, 96, 64, 16, @churn_target) do
      :ok ->
        case AtomLGFX.delete_sprite(handle, @churn_target) do
          :ok ->
            case maybe_reinit(handle, cycle) do
              :ok -> churn(handle, cycle + 1)
              error -> {:error, {:reinit_bus, cycle, error}}
            end

          error ->
            {:error, {:delete_sprite, cycle, error}}
        end

      error ->
        {:error, {:create_sprite, cycle, error}}
    end
  end

  defp maybe_reinit(_handle, cycle) when rem(cycle, @reinit_every) != 0, do: :ok
  defp maybe_reinit(handle, _cycle), do: AtomLGFX.reinit_bus(handle)

  defp heap_snapshot do
    %{
      free: :erlang.system_info(:esp32_free_heap_size),
      largest: :erlang.system_info(:esp32_largest_free_block),
      low_watermark: :erlang.system_info(:esp32_minimum_free_size)
    }
  end

  defp allocation_probe(handle), do: allocation_probe(handle, 0, [])

  defp allocation_probe(_handle, @probe_count, targets) do
    {:ok, :lists.reverse(targets), {:probe_limit_reached, @probe_count}}
  end

  defp allocation_probe(handle, index, targets) do
    target = @probe_first_target + index

    case AtomLGFX.create_sprite(handle, @probe_width, @probe_height, 16, target) do
      :ok ->
        allocation_probe(handle, index + 1, [target | targets])

      {:error, reason} ->
        {:ok, :lists.reverse(targets), {:allocation_stopped, length(targets), reason}}

      other ->
        {:error, {:create_sprite_unexpected_result, target, other}}
    end
  end

  defp delete_targets(_handle, []), do: :ok

  defp delete_targets(handle, [target | rest]) do
    case AtomLGFX.delete_sprite(handle, target) do
      :ok -> delete_targets(handle, rest)
      error -> {:error, {:delete_probe_sprite, target, error}}
    end
  end

  defp recovery_probe(handle) do
    with :ok <- AtomLGFX.create_sprite(handle, 32, 32, 16, @churn_target),
         :ok <- AtomLGFX.delete_sprite(handle, @churn_target) do
      :ok
    end
  end
end
