# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.NativeMovingIcons do
  @moduledoc false

  alias AtomLGFX.{Color, Native}
  alias SampleApp.Assets

  # This is a native rendering baseline, not a replacement for the regular
  # Elixir/AtomLGFX animation. Native drawing runs on a FreeRTOS task.
  @object_count 50
  @stats_interval_ms 1_000
  @invalid_state 259
  @handoff_sprite 1

  def run(_handle, _w, _h) do
    case start(@object_count) do
      :ok ->
        try do
          poll_stats(0, 0)
        after
          :ok = Native.moving_icons_stop()
        end

      error ->
        error
    end
  end

  def run_handoff(handle) do
    {:ok, w} = AtomLGFX.width(handle)
    {:ok, h} = AtomLGFX.height(handle)
    check(:start_write, Native.start_write())

    try do
      check(:reinit_during_write, Native.reinit_bus(), {:error, @invalid_state})
      check(:start_during_write, start(6), {:error, @invalid_state})
    after
      check(:end_write, Native.end_write())
    end

    check(:create_sprite, AtomLGFX.create_sprite(handle, 24, 24, 16, @handoff_sprite))
    check(:fill_sprite, AtomLGFX.fill_screen(handle, Color.white(), @handoff_sprite))

    try do
      check_handoff(handle, w, h, :blue)
      check_handoff(handle, w, h, :green)
      check(:delete_sprite, AtomLGFX.delete_sprite(handle, @handoff_sprite))

      check(:start_before_close, start(6))
      check(:frame_before_close, wait_for_frame(50))
      check(:close_while_running, AtomLGFX.close(handle))
      check(:stats_after_close, Native.moving_icons_stats(), {:error, @invalid_state})
      check(:reinit_after_close, Native.reinit_bus(), {:error, @invalid_state})
      check(:reopen, AtomLGFX.init(handle))
      check(:reinit_after_reopen, Native.reinit_bus())
    after
      check(:stop_during_cleanup, Native.moving_icons_stop())
    end
  end

  defp check_handoff(handle, w, h, color) do
    check(:start, start(6))
    check(:first_frame, wait_for_frame(50))
    check(:reinit_while_running, AtomLGFX.reinit_bus(handle), {:error, @invalid_state})
    check(:stop, Native.moving_icons_stop())
    check(:stop_again, Native.moving_icons_stop())
    check(:touch_before_reinit, check_touch(handle))
    check(:reinit, AtomLGFX.reinit_bus(handle))
    check(:width_after_reinit, AtomLGFX.width(handle), {:ok, w})
    check(:height_after_reinit, AtomLGFX.height(handle), {:ok, h})

    {:ok, rgb565} = Color.named_rgb565(color)
    check(:fill_screen, AtomLGFX.fill_screen(handle, rgb565))
    check(:push_preserved_sprite, AtomLGFX.push_sprite(handle, @handoff_sprite, 16, 16))
    check(:display, AtomLGFX.display(handle))

    IO.puts("spi_handoff draw=#{color}")
    check(:touch_after_reinit, check_touch(handle))
    Process.sleep(750)
    :ok
  end

  defp check_touch(handle) do
    touch = AtomLGFX.get_touch(handle)
    IO.puts("spi_handoff touch=#{inspect(touch)}")

    case touch do
      {:ok, _point} -> :ok
      {:error, :unsupported} -> :ok
      error -> error
    end
  end

  defp check(step, result, expected \\ :ok) do
    if result == expected do
      :ok
    else
      IO.puts(
        "spi_handoff failed step=#{step} expected=#{inspect(expected)} result=#{inspect(result)}"
      )

      :erlang.error(:spi_handoff_failed)
    end
  end

  defp start(count) do
    Native.moving_icons_start(Assets.icon(:info), Assets.icon(:alert), Assets.icon(:close), count)
  end

  defp wait_for_frame(0), do: {:error, :no_animation_frame}

  defp wait_for_frame(attempts) do
    case Native.moving_icons_stats() do
      {:ok, {frames, _, _}} when frames > 0 ->
        :ok

      {:ok, {0, _, _}} ->
        Process.sleep(100)
        wait_for_frame(attempts - 1)

      error ->
        error
    end
  end

  defp poll_stats(previous_frames, previous_elapsed_ms) do
    Process.sleep(@stats_interval_ms)

    case Native.moving_icons_stats() do
      {:ok, {frames, elapsed_ms, last_frame_us}} ->
        interval_ms = max(elapsed_ms - previous_elapsed_ms, 1)
        fps = div(max(frames - previous_frames, 0) * 1000, interval_ms)
        average_fps = if elapsed_ms > 0, do: div(frames * 1000, elapsed_ms), else: 0
        heap = heap_snapshot()

        IO.puts(
          "moving_icons_native stats " <>
            "obj_count=#{@object_count} fps=#{fps} average_fps=#{average_fps} " <>
            "frames=#{frames} elapsed_ms=#{elapsed_ms} " <>
            "last_frame_us=#{last_frame_us} " <>
            "free_heap=#{heap.free} largest_free_block=#{heap.largest} " <>
            "minimum_free_heap=#{heap.low_watermark}"
        )

        poll_stats(frames, elapsed_ms)

      error ->
        error
    end
  end

  defp heap_snapshot do
    %{
      free: :erlang.system_info(:esp32_free_heap_size),
      largest: :erlang.system_info(:esp32_largest_free_block),
      low_watermark: :erlang.system_info(:esp32_minimum_free_size)
    }
  end
end
