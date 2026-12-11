# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
#
# SPDX-License-Identifier: Apache-2.0

Code.require_file("../../examples/elixir/lib/sample_app/common_drawing.ex", __DIR__)

defmodule AtomLGFX.Compatibility.CommonDrawingTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.Facade
  alias SampleApp.CommonDrawing

  test "共通サンプルの命令列を符号化できる" do
    for {width, height} <- [{200, 144}, {320, 240}, {480, 320}, {800, 480}] do
      assert {:ok, commands} = CommonDrawing.commands(width, height)
      assert {:ok, binary} = Facade.prepare_batch(commands, [])
      assert byte_size(binary) > 1440
      assert {:ok, _decoded} = AtomLGFX.BinaryBatch.decode(binary)
      assert {:delete_sprite, 1} in commands
      assert {:delete_sprite, 2} in commands
    end
  end

  test "小さい画面を明示的に拒否する" do
    assert {:error, {:unsupported_display_size, {199, 144}}} =
             CommonDrawing.commands(199, 144)
  end
end
