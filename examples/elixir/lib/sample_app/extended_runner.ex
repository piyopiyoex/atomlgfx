# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.ExtendedRunner do
  @moduledoc false
  alias AtomLGFX, as: LGFX
  alias SampleApp.CommonVisualExtended, as: Visual

  def run(opts) do
    with :ok <- LGFX.init(opts) do
      try do
        with w when is_integer(w) <- LGFX.width(),
             h when is_integer(h) <- LGFX.height(),
             r when is_integer(r) <- LGFX.rotation(),
             :ok <- show_pages(Visual.pages(), {w, h, r}) do
          IO.puts("common_visual_extended render_complete (visual check required)")

          receive do
            :stop -> :ok
          end
        end
      after
        IO.puts("common_visual_extended cleanup=#{inspect(LGFX.close())}")
      end
    end
  end

  defp show_pages([], _base), do: :ok

  defp show_pages([page | rest], {w0, h0, r0} = base) do
    r = Visual.rotation(page)
    expected = if rem(r, 2) == rem(r0, 2), do: {w0, h0}, else: {h0, w0}
    IO.puts("common_visual_extended page=#{inspect(page)} start rotation=#{r}")

    with :ok <- LGFX.set_rotation(r),
         ^r <- LGFX.rotation(),
         {w, h} <- {LGFX.width(), LGFX.height()},
         :ok <- check_dimensions(expected, {w, h}),
         {:ok, commands} <- Visual.commands(page, w, h),
         :ok <- LGFX.render(commands) do
      IO.puts("common_visual_extended page=#{inspect(page)} ok viewport=#{w}x#{h}")
      if rest != [], do: Process.sleep(10_000)
      show_pages(rest, base)
    else
      error ->
        IO.puts("common_visual_extended page=#{inspect(page)} failed: #{inspect(error)}")
        {:error, {:visual_page_failed, page, error}}
    end
  end

  defp check_dimensions(expected, expected), do: :ok

  defp check_dimensions(expected, actual),
    do: {:error, {:unexpected_display_size, expected, actual}}
end
