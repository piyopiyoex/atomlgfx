# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.NifSmoke do
  @moduledoc false

  alias AtomLGFX.{Color, Native, RenderBatch}

  @rounds 120

  def run(open_options) when is_list(open_options) do
    IO.puts("nif_smoke start")

    try do
      with :ok <- AtomLGFX.init(open_options),
           :ok <- AtomLGFX.set_rotation(1),
           :ok <- Native.set_brightness(255),
           w when is_integer(w) and w > 0 <- AtomLGFX.width(),
           h when is_integer(h) and h > 0 <- AtomLGFX.height(),
           :ok <- smoke(w, h),
           :ok <- error_path_smoke(),
           :ok <- perf_smoke(w, h) do
        IO.puts("nif_smoke ok viewport=#{w}x#{h}")
        :ok
      else
        other ->
          IO.puts("nif_smoke failed result=#{inspect(other)}")
          {:error, {:nif_smoke_failed, other}}
      end
    after
      IO.puts("nif_smoke close=#{inspect(AtomLGFX.close())}")
    end
  end

  defp smoke(w, h) do
    cx = div(w, 2)
    cy = div(h, 2)

    with :ok <- write_session(fn -> draw_direct(w, h, cx, cy) end),
         :ok <- Native.display(),
         :ok <- Native.push_image(8, h - 16, 8, 8, checker_pixels()),
         :ok <-
           AtomLGFX.render(
             [
               {:fill_rect, w - 92, 8, 84, 28, 0x000F},
               {:draw_rect, w - 92, 8, 84, 28, :white},
               {:set_text_color, :white},
               {:draw_string, "NIF BATCH", w - 86, 17}
             ],
             display: true
           ) do
      IO.puts("nif_api_smoke ok")
      :ok
    end
  end

  defp draw_direct(w, h, cx, cy) do
    with :ok <- Native.clear(Color.black()),
         :ok <- Native.fill_screen(Color.black()),
         :ok <- Native.draw_pixel(cx, cy, Color.white()),
         :ok <- Native.draw_fast_hline(8, 42, w - 16, Color.cyan()),
         :ok <- Native.draw_fast_vline(cx, 48, max(8, h - 96), Color.cyan()),
         :ok <- Native.draw_line(8, 48, w - 9, h - 24, Color.yellow()),
         :ok <- Native.draw_rect(12, 52, 72, 42, Color.red()),
         :ok <- Native.fill_rect(18, 58, 60, 30, 0x7800),
         :ok <- Native.draw_round_rect(92, 52, 72, 42, 8, Color.green()),
         :ok <- Native.fill_round_rect(98, 58, 60, 30, 6, 0x03E0),
         :ok <- Native.draw_circle(cx, cy, 28, Color.blue()),
         :ok <- Native.fill_circle(cx, cy, 18, 0x000F),
         :ok <- Native.draw_ellipse(w - 64, cy, 32, 20, Color.magenta()),
         :ok <- Native.fill_ellipse(w - 64, cy, 20, 12, 0x780F),
         :ok <- Native.draw_arc(cx, h - 64, 22, 32, -45, 225, 0xFD20),
         :ok <- Native.fill_arc(cx, h - 64, 10, 18, 30, 300, 0x7BE0),
         :ok <- Native.draw_triangle(16, h - 56, 48, h - 24, 80, h - 56, Color.white()),
         :ok <- Native.fill_triangle(24, h - 52, 48, h - 30, 72, h - 52, 0x03EF),
         :ok <- Native.set_cursor(8, 8),
         :ok <- Native.set_text_size(1),
         :ok <- Native.set_text_datum(0),
         :ok <- Native.set_text_color(Color.white(), Color.black()),
         :ok <- Native.print("AtomLGFX NIF"),
         :ok <- Native.println(" direct"),
         :ok <- Native.draw_string("simple + fast", 8, 24) do
      :ok
    end
  end

  defp write_session(fun) when is_function(fun, 0) do
    with :ok <- Native.start_write() do
      try do
        fun.()
      after
        _ = Native.end_write()
      end
    end
  end

  defp error_path_smoke do
    case Native.fill_rect(0, 0, -1, 1, Color.white()) do
      {:error, :badarg} ->
        IO.puts("nif_error_path ok")
        :ok

      other ->
        {:error, {:unexpected_nif_error_result, other}}
    end
  end

  defp perf_smoke(w, h) do
    commands = build_fill_rect_commands(@rounds, w, h, [])

    with {:ok, batch, encode_us} <- encode_timed(commands),
         {:ok, direct_us} <- timed(fn -> draw_direct_rects(commands) end),
         :ok <- Native.fill_screen(Color.black()),
         {:ok, batch_us} <- timed(fn -> Native.batch(0, batch) end) do
      report_perf("encode_fill_rect_batch", @rounds, encode_us)
      report_perf("direct_fill_rect", @rounds, direct_us)
      report_perf("submit_fill_rect_batch", @rounds, batch_us)
      IO.puts("nif_perf speedup_x100=#{div(direct_us * 100, max(1, batch_us))}")
      :ok
    end
  end

  defp build_fill_rect_commands(0, _w, _h, acc), do: :lists.reverse(acc)

  defp build_fill_rect_commands(remaining, w, h, acc) do
    index = remaining - 1
    rect_w = max(4, div(w, 12))
    rect_h = max(4, div(h, 12))
    x = rem(index * 7, max(1, w - rect_w))
    y = rem(index * 11, max(1, h - rect_h))
    color = :lists.nth(rem(index, 6) + 1, [:white, :red, :green, :blue, :yellow, :cyan])

    build_fill_rect_commands(
      remaining - 1,
      w,
      h,
      [{:fill_rect, x, y, rect_w, rect_h, color} | acc]
    )
  end

  defp draw_direct_rects([]), do: :ok

  defp draw_direct_rects([{:fill_rect, x, y, w, h, color} | rest]) do
    with {:ok, rgb565} <- Color.normalize_display(color),
         :ok <- Native.fill_rect(x, y, w, h, rgb565) do
      draw_direct_rects(rest)
    end
  end

  defp timed(fun) when is_function(fun, 0) do
    start_us = :erlang.monotonic_time(:microsecond)

    case fun.() do
      :ok -> {:ok, max(1, :erlang.monotonic_time(:microsecond) - start_us)}
      other -> {:error, {:timed_operation_failed, other}}
    end
  end

  defp encode_timed(commands) do
    start_us = :erlang.monotonic_time(:microsecond)

    case RenderBatch.encode(commands) do
      {:ok, batch} ->
        {:ok, batch, max(1, :erlang.monotonic_time(:microsecond) - start_us)}

      other ->
        {:error, {:batch_encoding_failed, other}}
    end
  end

  defp report_perf(label, commands, elapsed_us) do
    per_command_us = div(elapsed_us, commands)
    commands_per_sec = div(commands * 1_000_000, elapsed_us)

    IO.puts(
      "NIF_PERF label=#{label} commands=#{commands} elapsed_us=#{elapsed_us} per_command_us=#{per_command_us} commands_per_sec=#{commands_per_sec}"
    )
  end

  defp checker_pixels do
    pixels = [
      0xF800,
      0x001F,
      0xF800,
      0x001F,
      0x001F,
      0xF800,
      0x001F,
      0xF800
    ]

    pixels
    |> List.duplicate(8)
    |> List.flatten()
    |> AtomLGFX.Color.pixels_le()
  end
end
