# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.FastListVisual do
  @moduledoc false
  alias AtomLGFX, as: LGFX

  @sprite 1
  @red 0xF800
  @green 0x07E0
  @blue 0x001F
  @black 0x0000

  def run(handle, w, h) when w >= 320 and h >= 240 do
    with :ok <- LGFX.create_sprite(handle, 40, 24, 16, @sprite) do
      try do
        with :ok <- LGFX.fill_screen(handle, @blue),
             :ok <- LGFX.fill_screen(handle, @black, @sprite),
             :ok <- LGFX.fill_rect(handle, 0, 0, 12, 24, @red, @sprite),
             :ok <- LGFX.fill_rect(handle, 28, 0, 12, 24, @green, @sprite),
             :ok <- LGFX.set_pivot(handle, @sprite, 20, 12),
             :ok <- row(handle, 50, "NONE", []),
             :ok <- row(handle, 125, "BLACK KEY", transparent: @black),
             :ok <- row(handle, 200, "RED KEY", transparent: @red),
             :ok <- green_row(handle, h),
             :ok <- LGFX.display(handle) do
          IO.puts("fast_list_visual render_complete (visual check required)")
          Process.sleep(15_000)
          :ok
        end
      after
        IO.puts("fast_list_visual delete=#{inspect(LGFX.delete_sprite(handle, @sprite))}")
      end
    end
  end

  def run(_handle, w, h), do: {:error, {:unsupported_display_size, {w, h}}}

  defp green_row(handle, h) when h >= 310 do
    row(handle, 275, "GREEN KEY", transparent: @green)
  end

  defp green_row(_handle, _h), do: :ok

  defp row(handle, y, title, opts) do
    instances = [
      {@sprite, 80, y, 0, 1536, 1024},
      {@sprite, 224, y, 9000, 1536, 1024}
    ]

    with :ok <- LGFX.draw_string(handle, 8, y - 42, title),
         :ok <- LGFX.push_rotate_zoom_list_to(handle, 0, instances, opts) do
      IO.puts("fast_list_visual #{title} ok")
      :ok
    end
  end
end
