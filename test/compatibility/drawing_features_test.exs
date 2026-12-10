# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.Compatibility.DrawingFeaturesTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.{BinaryBatch, Color, Facade}

  test "rejects invalid sprite lifecycle, image payloads and text scales before drawing" do
    for id <- [:screen, 0, 255] do
      assert AtomLGFX.render([{:create_sprite, id, 2, 2}]) ==
               {:error, {:invalid_target, id}}

      assert AtomLGFX.render([{:delete_sprite, id}]) == {:error, {:invalid_target, id}}
    end

    assert AtomLGFX.render([{:target, 1}, {:delete_sprite, 1}]) ==
             {:error, {:sprite_in_use, 1}}

    for command <- [
          {:create_sprite, 1, 0, 2},
          {:create_sprite, 1, 32768, 2},
          {:create_sprite, 1, 2, 2, 3},
          {:push_rgb565, 0, 0, 2, 1, <<0, 0>>},
          {:push_rgb565, 32768, 0, 1, 1, <<0, 0>>},
          {:set_text_size, 0},
          {:set_text_size, 64},
          {:set_text_size, 2, 0.0001}
        ] do
      assert AtomLGFX.render([command]) == {:error, {:invalid_command, command}}
    end

    assert AtomLGFX.render([{:set_font, :unknown}]) == {:error, {:invalid_font, :unknown}}
  end

  test "common text scales enforce the exact range and quantize to 1/1024" do
    commands = [
      {:set_text_size, 1 / 1024},
      {:set_text_size, 65535 / 1024},
      {:set_text_size, 1.1, 2.2}
    ]

    assert {:ok, binary} = Facade.prepare_batch(commands, display: false)

    assert {:ok,
            [
              %{op: :set_text_size, scale_x1024: 1, scale_y1024: 1},
              %{op: :set_text_size, scale_x1024: 65535, scale_y1024: 65535},
              %{op: :set_text_size, scale_x1024: 1126, scale_y1024: 2253}
            ]} = BinaryBatch.decode(binary)

    for command <- [
          {:set_text_size, 0.0009},
          {:set_text_size, 63.9999},
          {:set_text_size, :invalid},
          {:set_text_size, 1, 0.0009}
        ] do
      assert Facade.prepare_batch([command], display: false) ==
               {:error, {:invalid_command, command}}
    end
  end

  test "new commands encode and decode without changing the legacy font opcode" do
    pixels = Color.pixels_le([0xF800, 0x07E0])

    commands = [
      {:create_sprite, 254, 2, 1},
      {:target, 254},
      {:set_text_size, 2, 3},
      {:set_font, :ascii},
      {:set_font, :jp},
      {:push_rgb565, -1, 0, 2, 1, pixels},
      {:target, :screen},
      {:push_sprite, 254, 0, 0, :red},
      {:delete_sprite, 254}
    ]

    assert {:ok, binary} = Facade.prepare_batch(commands, display: false)
    assert {:ok, decoded} = BinaryBatch.decode(binary)

    assert [
             %{op: :create_sprite, id: 254, width: 2, height: 1, depth: 16},
             %{op: :target, target: 254},
             %{op: :set_text_size, scale_x1024: 2048, scale_y1024: 3072},
             %{op: :set_font, font: :ascii},
             %{op: :set_font, font: :jp},
             %{op: :push_rgb565, x: -1, y: 0, width: 2, height: 1, pixels: ^pixels},
             %{op: :target, target: 0},
             %{op: :push_sprite, source_target: 254, x: 0, y: 0, transparent: {:rgb565, 0xF800}},
             %{op: :delete_sprite, id: 254}
           ] = decoded

    assert BinaryBatch.set_text_font_preset(:ascii) != <<0xF3, 0>>
    assert {:error, _} = BinaryBatch.decode(<<0xF6, 0, 0, 0, 0, 2, 0, 1, 0, 0, 0>>)
  end
end
