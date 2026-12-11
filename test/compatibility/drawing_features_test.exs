# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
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

  test "common primitive and text input ranges are enforced before drawing" do
    for command <- [
          {:draw_pixel, nil, 0, :red},
          {:draw_pixel, -32769, 0, :red},
          {:draw_line, 0, 0, 32768, 0, :red},
          {:draw_fast_hline, 0, 0, 0, :red},
          {:draw_fast_vline, 0, 0, 65536, :red},
          {:draw_rect, 0, 0, -1, 1, :red},
          {:fill_rect, 0, 0, 1, 65536, :red},
          {:draw_round_rect, 0, 0, 1, 1, 0, :red},
          {:fill_round_rect, 0, 0, 1, 1, 65536, :red},
          {:draw_circle, 0, 0, 0, :red},
          {:fill_circle, 0, 0, -1, :red},
          {:draw_triangle, 0, 0, 1, 1, 32768, 0, :red},
          {:fill_triangle, 0, 0, 1, 1, 0, -32769, :red},
          {:set_cursor, 32768, 0},
          {:draw_string, "A", 0, -32769},
          {:draw_string, "", 0, 0},
          {:draw_string, <<65, 0, 66>>, 0, 0},
          {:draw_string, :binary.copy("A", 65536), 0, 0},
          {:print, <<65, 0, 66>>},
          {:println, :binary.copy("A", 65536)}
        ] do
      assert Facade.prepare_batch([{:fill_screen, :black}, command], display: false) ==
               {:error, {:invalid_command, command}}
    end

    # Host encoding only: no oversized physical drawing is attempted.
    commands = [
      {:draw_pixel, -32768, 32767, :red},
      {:draw_line, -32768, 0, 32767, 0, :red},
      {:draw_fast_hline, 0, 0, 1, :red},
      {:draw_fast_vline, 0, 0, 65535, :red},
      {:fill_rect, 0, 0, 65535, 1, :red},
      {:draw_round_rect, 0, 0, 1, 1, 1, :red},
      {:fill_circle, 0, 0, 1, :red},
      {:set_cursor, -32768, 32767},
      {:draw_string, :binary.copy("A", 65535), 0, 0},
      {:print, ""},
      {:println, ""}
    ]

    assert {:ok, _} = Facade.prepare_batch(commands, display: false)
  end

  test "regenerate an old middle_center datum batch from its original named command" do
    # Old named mapping used 4, which is now the valid middle_left value.
    old = BinaryBatch.batch([BinaryBatch.set_text_datum(4)])
    assert {:ok, [%{op: :set_text_datum, datum: 4}]} = BinaryBatch.decode(old)

    source = [{:set_text_datum, :middle_center}]
    assert {:ok, regenerated} = AtomLGFX.RenderBatch.encode(source, display: false)
    assert {:ok, [%{op: :set_text_datum, datum: 5}]} = BinaryBatch.decode(regenerated)
    assert regenerated != old
    assert Facade.prepare_batch(source, display: false) == {:ok, regenerated}
  end

  test "common sprite transforms enforce ranges before native execution" do
    for command <- [
          {:set_pivot, -32769, 0},
          {:set_pivot, 0, 32768},
          {:set_pivot, 0.5, 0},
          {:push_rotate_zoom, 1, 32768, 0, 0, 1},
          {:push_rotate_zoom, 1, 0, -32769, 0, 1},
          {:push_rotate_zoom, 1, 0.5, 0, 0, 1},
          {:push_rotate_zoom, 1, 0, 0, nil, 1},
          {:push_rotate_zoom, 1, 0, 0, -360.1, 1},
          {:push_rotate_zoom, 1, 0, 0, 360.1, 1, 1},
          {:push_rotate_zoom, 1, 0, 0, 0, 0},
          {:push_rotate_zoom, 1, 0, 0, 0, -1},
          {:push_rotate_zoom, 1, 0, 0, 0, 1.0e-50},
          {:push_rotate_zoom, 1, 0, 0, 0, 1.0e40},
          {:push_rotate_zoom, 1, 0, 0, 0, 0.0009},
          {:push_rotate_zoom, 1, 0, 0, 0, 64, 1},
          {:push_rotate_zoom, 1, 0, 0, 0, 1, 64, :red},
          {:push_rotate_zoom, 1, 0, 0, 0, 1, nil, :red}
        ] do
      assert Facade.prepare_batch([{:fill_screen, :black}, command], display: false) ==
               {:error, {:invalid_command, command}}
    end

    # Encoding/decoding only: do not render extreme sizes on a device.
    commands = [
      {:set_pivot, -32768, 32767},
      {:push_rotate_zoom, 1, -32768, 32767, -360, 1 / 1024},
      {:push_rotate_zoom, 1, 0, 0, 360, 65535 / 1024, 1.1},
      {:push_rotate_zoom, 1, 0, 0, 12.345, 1.2345, 2.3456, :red}
    ]

    assert {:ok, binary} = Facade.prepare_batch(commands, display: false)

    assert {:ok,
            [
              %{op: :set_pivot},
              %{op: :push_rotate_zoom, angle_deg: -360.0, zoom_x: lo, zoom_y: lo_y},
              %{op: :push_rotate_zoom, angle_deg: 360.0, zoom_x: hi, zoom_y: zy},
              %{
                op: :push_rotate_zoom,
                angle_deg: a,
                zoom_x: sx,
                zoom_y: sy,
                transparent: {:rgb565, 0xF800}
              }
            ]} = BinaryBatch.decode(binary)

    assert lo == 1 / 1024
    assert lo_y == lo
    assert hi == 65535 / 1024
    assert_in_delta zy, 1.1, 0.000001
    assert_in_delta a, 12.345, 0.000001
    assert_in_delta sx, 1.2345, 0.000001
    assert_in_delta sy, 2.3456, 0.000001
  end
end
