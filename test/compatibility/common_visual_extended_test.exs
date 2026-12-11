# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

Code.require_file("../../examples/elixir/lib/sample_app/common_visual_extended.ex", __DIR__)

defmodule AtomLGFX.Compatibility.CommonVisualExtendedTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.{BinaryBatch, Facade}
  alias SampleApp.CommonVisualExtended, as: Visual

  test "all rotation, depth and transformation pages encode and decode" do
    assert length(Visual.pages()) == 15

    for page <- Visual.pages() do
      r = Visual.rotation(page)
      {w, h} = if rem(r, 2) == 0, do: {320, 480}, else: {480, 320}
      assert {:ok, commands} = Visual.commands(page, w, h)
      assert {:ok, batch} = Facade.prepare_batch(commands, [])
      assert {:ok, _decoded} = BinaryBatch.decode(batch)
    end
  end

  test "rejects unknown pages and insufficient dimensions" do
    assert {:error, {:unknown_visual_page, :unknown}} = Visual.commands(:unknown, 320, 480)

    assert {:error, {:unsupported_display_size, {319, 480}}} =
             Visual.commands({:rotation, 0}, 319, 480)
  end
end
