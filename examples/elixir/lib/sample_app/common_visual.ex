# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.CommonVisual do
  @moduledoc false

  alias AtomLGFX, as: LGFX

  @hold_ms 15_000
  @pages [colors: 1, datum: 1, fonts: 1, rgb565_r0: 0, rgb565_r1: 1, sprites: 1]

  # 各行は赤・緑・青の順。転送時の swapBytes などに依存しない LE RGB565。
  @pixels for _row <- 1..24,
              color <- [0xF800, 0x07E0, 0x001F],
              _col <- 1..20,
              into: <<>>,
              do: <<color::little-16>>

  @colors [
    {:red, "RED", 12, 48},
    {:green, "GREEN", 132, 48},
    {:blue, "BLUE", 252, 48},
    {:white, "WHITE", 372, 48},
    {:orange, "ORANGE", 12, 180},
    {:purple, "PURPLE", 132, 180},
    {:pink, "PINK", 252, 180},
    {:light_grey, "LIGHT GREY", 372, 180}
  ]

  @color_commands for {color, label, x, y} <- @colors,
                      command <- [
                        {:fill_rect, x, y, 96, 82, color},
                        {:draw_string, label, x, y + 88}
                      ],
                      do: command

  @datum_positions [
    {:top_left, 128, 85},
    {:top_center, 264, 85},
    {:top_right, 400, 85},
    {:middle_left, 128, 150},
    {:middle_center, 264, 150},
    {:middle_right, 400, 150},
    {:bottom_left, 128, 215},
    {:bottom_center, 264, 215},
    {:bottom_right, 400, 215},
    {:baseline_left, 128, 280},
    {:baseline_center, 264, 280},
    {:baseline_right, 400, 280}
  ]

  @datum_commands for {datum, x, y} <- @datum_positions,
                      command <- [
                        {:draw_fast_hline, x - 28, y, 57, :dark_grey},
                        {:draw_fast_vline, x, y - 20, 41, :dark_grey},
                        {:set_text_datum, datum},
                        {:draw_string, "Ag", x, y},
                        {:draw_pixel, x, y, :yellow}
                      ],
                      do: command

  def pages, do: @pages

  def run(open_options) do
    IO.puts("common_visual start")

    case LGFX.init(open_options) do
      :ok ->
        try do
          case show_pages(pages()) do
            :ok ->
              IO.puts("common_visual render_complete (visual check required)")

              receive do
                :stop -> :ok
              end

            error ->
              IO.puts("common_visual failed: #{inspect(error)}")
              error
          end
        after
          IO.puts("common_visual cleanup=#{inspect(LGFX.close())}")
        end

      error ->
        IO.puts("common_visual init failed: #{inspect(error)}")
        error
    end
  end

  defp show_pages([]), do: :ok

  defp show_pages([{page, rotation} | rest]) do
    IO.puts("common_visual page=#{page} rotation=#{rotation} start")

    with :ok <- LGFX.set_rotation(rotation),
         width when is_integer(width) <- LGFX.width(),
         height when is_integer(height) <- LGFX.height(),
         {:ok, commands} <- commands(page, width, height),
         :ok <- LGFX.render(commands) do
      IO.puts("common_visual page=#{page} ok viewport=#{width}x#{height}")

      if rest != [], do: Process.sleep(@hold_ms)
      show_pages(rest)
    end
  end

  # 画面ごとの命令列はホストでも符号化を確認できるよう分離する。
  def commands(page, width, height)
      when page in [:colors, :datum, :fonts, :sprites, :rgb565_r1] and
             is_integer(width) and width in 480..32767 and
             is_integer(height) and height in 320..32767 do
    {:ok, page_commands(page, width, height)}
  end

  def commands(:rgb565_r0, width, height)
      when is_integer(width) and width in 320..32767 and
             is_integer(height) and height in 480..32767 do
    {:ok, page_commands(:rgb565_r0, width, height)}
  end

  def commands(_page, width, height), do: {:error, {:unsupported_display_size, {width, height}}}

  defp header(title) do
    [
      {:fill_screen, :black},
      {:set_font, :ascii},
      {:set_text_size, 2},
      {:set_text_color, :white},
      {:set_text_datum, :top_left},
      {:draw_string, title, 8, 8},
      {:set_text_size, 1}
    ]
  end

  defp page_commands(:colors, _width, _height) do
    header("A COLORS") ++ @color_commands
  end

  defp page_commands(:datum, _width, _height) do
    header("B DATUM") ++
      [
        {:set_text_datum, :top_center},
        {:draw_string, "LEFT", 128, 40},
        {:draw_string, "CENTER", 264, 40},
        {:draw_string, "RIGHT", 400, 40},
        {:set_text_datum, :top_left},
        {:draw_string, "TOP", 8, 85},
        {:draw_string, "MIDDLE", 8, 150},
        {:draw_string, "BOTTOM", 8, 215},
        {:draw_string, "BASELINE", 8, 280},
        {:set_text_size, 2}
      ] ++ @datum_commands
  end

  defp page_commands(:fonts, width, _height) do
    x = div(width, 2)

    header("C FONTS") ++
      [
        {:set_text_size, 2},
        {:set_text_color, :yellow},
        {:set_text_datum, :top_center},
        {:draw_string, "ASCII Ag", x, 52},
        # フォントだけを変え、倍率・色・datum を再設定しない。
        {:set_font, :jp},
        {:draw_string, "こんにちは", x, 98},
        {:draw_string, "日本語テキスト", x, 146},
        {:draw_string, "温度 湿度 開始 停止", x, 194},
        {:set_font, :ascii},
        {:draw_string, "ASCII Ag", x, 260}
      ]
  end

  defp page_commands(page, width, _height) when page in [:rgb565_r0, :rgb565_r1] do
    title = if page == :rgb565_r0, do: "D RGB565 R0", else: "E RGB565 R1"
    x = div(width - 60, 2)

    header(title) ++
      [
        {:draw_string, "RECT", 8, 55},
        {:fill_rect, x, 48, 20, 24, :red},
        {:fill_rect, x + 20, 48, 20, 24, :green},
        {:fill_rect, x + 40, 48, 20, 24, :blue},
        {:draw_string, "RAW", 8, 99},
        {:push_rgb565, x, 92, 60, 24, @pixels},
        {:draw_string, "SPRITE", 8, 143},
        {:create_sprite, 1, 60, 24},
        {:target, 1},
        {:push_rgb565, 0, 0, 60, 24, @pixels},
        {:target, :screen},
        {:push_sprite, 1, x, 136},
        {:delete_sprite, 1},
        {:draw_string, "LEFT CLIP: GREEN BLUE", 8, 188},
        {:push_rgb565, -20, 202, 60, 24, @pixels},
        {:draw_string, "RIGHT CLIP: RED GREEN", 8, 246},
        {:push_rgb565, width - 40, 260, 60, 24, @pixels}
      ]
  end

  defp page_commands(:sprites, _width, _height) do
    header("F SPRITES") ++
      [
        {:create_sprite, 1, 80, 40},
        {:target, 1},
        {:fill_rect, 0, 0, 40, 40, :red},
        {:fill_rect, 40, 0, 40, 40, :green},
        {:set_pivot, 40, 20},
        {:target, :screen},
        {:push_rotate_zoom, 1, 116, 130, 0, 2.0, 2.0},
        {:push_rotate_zoom, 1, 350, 130, 90, 2.0, 2.0},
        {:draw_string, "0 DEG / 2X", 72, 218},
        {:draw_string, "90 DEG / 2X", 300, 218},
        {:fill_rect, 130, 235, 220, 70, :blue},
        {:push_rotate_zoom, 1, 240, 270, 0, 1.5, 1.5, :red},
        {:draw_string, "KEY", 8, 260},
        {:delete_sprite, 1}
      ]
  end
end
