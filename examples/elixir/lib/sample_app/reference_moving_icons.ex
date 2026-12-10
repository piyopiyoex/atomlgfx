# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.ReferenceMovingIcons do
  @moduledoc false

  alias AtomLGFX.Examples.MovingIcons.Reference
  alias SampleApp.Assets

  def run(handle, width, height, opts \\ []) do
    adapter = %{
      create: fn id, w, h -> AtomLGFX.create_sprite(handle, w, h, 16, id) end,
      delete: fn id -> AtomLGFX.delete_sprite(handle, id) end,
      load: fn id -> load(handle, id) end,
      render: fn commands, present? ->
        AtomLGFX.render(handle, Enum.map(commands, &translate/1), display: present?)
      end,
      allocation_error?: fn reason -> reason in [257, :out_of_memory, :no_mem] end,
      yield: fn -> Process.sleep(1) end
    }

    Reference.run(adapter, width, height, opts)
  end

  defp load(handle, id) do
    name = elem({:info, :alert, :close}, id - 1)

    with :ok <- AtomLGFX.set_swap_bytes(handle, true, id) do
      try do
        with :ok <- AtomLGFX.push_image_rgb565(handle, 0, 0, 32, 32, Assets.icon(name), 0, id),
             :ok <- AtomLGFX.set_pivot(handle, id, 16, 16) do
          :ok
        end
      after
        AtomLGFX.set_swap_bytes(handle, false, id)
      end
    end
  end

  # 共通 facade の導入前は、現在の公開 API に合わせて変換する。
  defp translate({:target, :screen}), do: {:target, 0}
  defp translate({:set_font, :ascii}), do: {:set_text_font_preset, :ascii}
  defp translate(command), do: command
end
