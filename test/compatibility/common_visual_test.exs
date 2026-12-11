# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

Code.require_file("../../examples/elixir/lib/sample_app/common_visual.ex", __DIR__)

defmodule AtomLGFX.Compatibility.CommonVisualTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.{BinaryBatch, Facade}
  alias SampleApp.CommonVisual

  test "全目視検証画面の命令列を符号化・復号できる" do
    for {page, rotation} <- CommonVisual.pages() do
      {width, height} = if rotation == 0, do: {320, 480}, else: {480, 320}
      assert {:ok, commands} = CommonVisual.commands(page, width, height)
      assert {:ok, binary} = Facade.prepare_batch(commands, [])
      assert {:ok, _decoded} = BinaryBatch.decode(binary)
    end
  end

  test "目視検証に必要な画面サイズを検証する" do
    for {page, width, height} <- [{:colors, 479, 320}, {:datum, 480, 319}, {:rgb565_r0, 320, 479}] do
      assert CommonVisual.commands(page, width, height) ==
               {:error, {:unsupported_display_size, {width, height}}}
    end
  end
end
