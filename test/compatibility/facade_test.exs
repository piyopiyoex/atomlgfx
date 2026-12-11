# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.Compatibility.FacadeTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.{Facade, RenderBatch}

  test "common facade rejects invalid options and command input before native execution" do
    assert AtomLGFX.init(%{}) == {:error, {:invalid_options, %{}}}
    assert AtomLGFX.render(:invalid) == {:error, {:invalid_commands, :invalid}}

    assert AtomLGFX.render([], display: :invalid) ==
             {:error, {:invalid_options, [display: :invalid]}}

    assert AtomLGFX.render([], unknown: true) == {:error, {:invalid_options, [unknown: true]}}
    assert AtomLGFX.render([{:fill_screen, :unknown}]) == {:error, {:invalid_color, :unknown}}
    assert AtomLGFX.render([{:set_text_datum, 5}]) == {:error, {:invalid_text_datum, 5}}

    assert AtomLGFX.render([{:unknown_command}]) ==
             {:error, {:invalid_command, {:unknown_command}}}

    assert AtomLGFX.set_rotation(8) == {:error, {:invalid_rotation, 8}}
    assert AtomLGFX.Font.normalize(:ascii) == {:ok, :ascii}
    assert AtomLGFX.Font.normalize(:jp) == {:ok, :jp}
    assert AtomLGFX.Font.normalize(:unknown) == {:error, {:invalid_font, :unknown}}
  end

  test "common render options accept only one boolean display option" do
    clear = {:fill_screen, :black}

    assert Facade.prepare_batch([clear], display: true) ==
             Facade.prepare_batch([clear], [])

    assert Facade.prepare_batch([clear], display: false) ==
             RenderBatch.encode([clear], display: false)

    for opts <- [
          [display: true, display: false],
          [display: true, unknown: false],
          [:display],
          %{}
        ] do
      assert Facade.prepare_batch([clear], opts) == {:error, {:invalid_options, opts}}
    end
  end

  test "prepare_batch appends only a necessary final presentation" do
    clear = {:fill_screen, :black}

    assert Facade.prepare_batch([clear], []) ==
             RenderBatch.encode([clear, :display], display: false)

    assert Facade.prepare_batch([clear, :display], []) ==
             RenderBatch.encode([clear, :display], display: false)

    assert Facade.prepare_batch([:display, clear], []) ==
             RenderBatch.encode([:display, clear, :display], display: false)

    assert Facade.prepare_batch([:display, clear], display: false) ==
             RenderBatch.encode([:display, clear], display: false)

    assert Facade.prepare_batch([], []) == {:ok, <<>>}

    assert Facade.prepare_batch([{:target, :screen}, clear], display: false) ==
             RenderBatch.encode([{:target, 0}, clear], display: false)
  end

  test "host fallback distinguishes unavailable native runtime from an uninitialized device" do
    assert AtomLGFX.init() == {:error, {:native_error, :nif_not_loaded}}
    assert AtomLGFX.width() == {:error, {:native_error, :nif_not_loaded}}
    assert AtomLGFX.rotation() == {:error, {:native_error, :nif_not_loaded}}
    assert AtomLGFX.render([]) == {:error, {:native_error, :nif_not_loaded}}
  end

  test "legacy handle init and render arities remain callable" do
    assert {:ok, handle} = AtomLGFX.open()
    assert is_reference(handle)
    assert AtomLGFX.init(handle) == :nif_not_loaded
    assert AtomLGFX.init(make_ref()) == {:error, :invalid_handle}
  end

  test "formats shared error reasons without losing the legacy fallback" do
    for {reason, expected} <- [
          {:not_initialized, "display is not initialized"},
          {:already_initialized, "display is already initialized"},
          {:resource_busy, "resource is busy"},
          {:out_of_memory, "out of memory"},
          {{:invalid_commands, 42}, "invalid commands 42"},
          {{:invalid_command, 42}, "invalid command 42"},
          {{:invalid_options, 42}, "invalid options 42"},
          {{:invalid_color, 42}, "invalid color 42"},
          {{:invalid_font, 42}, "invalid font 42"},
          {{:invalid_text_datum, 42}, "invalid text datum 42"},
          {{:invalid_target, 42}, "invalid target 42"},
          {{:invalid_rotation, 42}, "invalid rotation 42"},
          {{:sprite_not_found, 42}, "sprite not found 42"},
          {{:sprite_already_exists, 42}, "sprite already exists 42"},
          {{:sprite_in_use, 42}, "sprite is in use 42"},
          {{:invalid_sprite_transfer, 42}, "invalid sprite transfer 42"},
          {{:unsupported_font, 42}, "unsupported font 42"},
          {{:unsupported_operation, 42}, "unsupported operation 42"},
          {{:native_error, :unknown}, "native error: :unknown"},
          {{:command_failed, 0, :push_sprite, {:sprite_not_found, 42}},
           "command 0 :push_sprite failed: sprite not found 42"},
          {:unknown, ":unknown"}
        ] do
      assert AtomLGFX.Errors.format_error(reason) == expected
    end
  end

  test "legacy PRZL list preserves RGB565 keys, indexed keys and fixed-point boundaries" do
    alias AtomLGFX.{BinaryBatch, Sprites}

    instances = [{1, -32768, 32767, 0, 1, 65535}, {254, 0, -1, 35999, 1024, 2048}]
    opts = [transparent: {:rgb565, 0xF800}, y_offset: -32768, approx_cull: true]
    assert {:ok, 0, payload} = Sprites.encode_push_rotate_zoom_list_payload(instances, opts)

    # This is the original PRZL version 1 wire layout, not a new encoding.
    assert payload ==
             <<?P, ?R, ?Z, ?L, 1, 3, 0xF800::little-16, -32768::little-signed-16, 2::little-16, 1,
               0, -32768::little-signed-16, 32767::little-signed-16, 0::little-16, 1::little-16,
               65535::little-16, 254, 0, 0::little-signed-16, -1::little-signed-16,
               35999::little-16, 1024::little-16, 2048::little-16>>

    batch = BinaryBatch.push_rotate_zoom_list(instances, opts)
    assert <<_opcode, 0::little-16, ^payload::binary>> = batch

    assert {:ok,
            [
              %{
                op: :push_rotate_zoom_list,
                transparent: {:rgb565, 0xF800},
                y_offset: -32768,
                approx_cull: true,
                instances: decoded
              }
            ]} =
             BinaryBatch.decode(batch)

    assert decoded == [
             %{
               source_target: 1,
               x: -32768,
               y: 32767,
               angle_cdeg: 0,
               zoom_x1024: 1,
               zoom_y1024: 65535
             },
             %{
               source_target: 254,
               x: 0,
               y: -1,
               angle_cdeg: 35999,
               zoom_x1024: 1024,
               zoom_y1024: 2048
             }
           ]

    for {key, expected} <- [{nil, nil}, {0, {:rgb565, 0}}, {{:index, 7}, {:index, 7}}] do
      options = if is_nil(key), do: [], else: [transparent: key]

      assert {:ok,
              [
                %{
                  op: :push_rotate_zoom_list,
                  transparent: ^expected,
                  approx_cull: false,
                  y_offset: 0
                }
              ]} =
               BinaryBatch.decode(BinaryBatch.push_rotate_zoom_list(instances, options))
    end
  end

  test "legacy PRZL list rejects malformed records and options on the host" do
    alias AtomLGFX.Sprites
    valid = {1, 0, 0, 0, 1024, 1024}
    assert {:error, :empty_batch} = Sprites.encode_push_rotate_zoom_list_payload([])

    for invalid <- [
          {0, 0, 0, 0, 1024, 1024},
          {255, 0, 0, 0, 1024, 1024},
          {1, 32768, 0, 0, 1024, 1024},
          {1, 0, -32769, 0, 1024, 1024},
          {1, 0, 0, 36000, 1024, 1024},
          {1, 0, 0, -1, 1024, 1024},
          {1, 0, 0, 0, 0, 1024},
          {1, 0, 0, 0, 1024, 65536}
        ] do
      assert {:error, {:bad_sprite_transform_instance, ^invalid}} =
               Sprites.encode_push_rotate_zoom_list_payload([invalid])
    end

    assert {:error, {:bad_y_offset, 32768}} =
             Sprites.encode_push_rotate_zoom_list_payload([valid], y_offset: 32768)

    assert {:error, {:bad_transparent_color, :red}} =
             Sprites.encode_push_rotate_zoom_list_payload([valid], transparent: :red)

    assert {:error, {:bad_approx_cull, :invalid}} =
             Sprites.encode_push_rotate_zoom_list_payload([valid], approx_cull: :invalid)
  end
end
