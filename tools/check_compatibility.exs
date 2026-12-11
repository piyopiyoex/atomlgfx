# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

# Host-only checks against the documented common subset, not all exports.
ExUnit.start()

defmodule LGFXCrossCompatibilityTest do
  use ExUnit.Case, async: true

  @facades [AtomLGFX, LovyanGFX]
  @colors [AtomLGFX.Color, LovyanGFX.Color]
  @datums [AtomLGFX.TextDatum, LovyanGFX.TextDatum]

  @common_facade [
    init: 0,
    init: 1,
    render: 1,
    render: 2,
    display: 0,
    close: 0,
    width: 0,
    height: 0,
    rotation: 0,
    set_rotation: 1
  ]

  @named_colors [
    black: 0x0000,
    navy: 0x000F,
    dark_green: 0x03E0,
    dark_cyan: 0x03EF,
    maroon: 0x7800,
    purple: 0x780F,
    olive: 0x7BE0,
    light_grey: 0xD69A,
    light_gray: 0xD69A,
    dark_grey: 0x7BEF,
    dark_gray: 0x7BEF,
    blue: 0x001F,
    green: 0x07E0,
    cyan: 0x07FF,
    red: 0xF800,
    magenta: 0xF81F,
    yellow: 0xFFE0,
    white: 0xFFFF,
    orange: 0xFDA0,
    green_yellow: 0xB7E0,
    pink: 0xFE19,
    brown: 0x9A60,
    gold: 0xFEA0,
    silver: 0xC618,
    sky_blue: 0x867D,
    violet: 0x915C,
    grey: 0x8410,
    gray: 0x8410,
    transparent: 0x0120
  ]

  test "both facades expose the common public functions" do
    for module <- @facades do
      assert Code.ensure_loaded?(module)

      for {name, arity} <- @common_facade do
        assert function_exported?(module, name, arity),
               "#{inspect(module)} missing #{name}/#{arity}"
      end
    end
  end

  test "named colors match the agreed RGB565 values" do
    for module <- @colors, {name, expected} <- @named_colors do
      assert module.named_rgb565(name) == {:ok, expected}
      assert module.normalize(name) == {:ok, expected}
      assert apply(module, name, []) == expected
    end
  end

  test "color normalization, conversions and little-endian pixels agree" do
    for module <- @colors do
      assert module.normalize({:rgb, 255, 0, 0}) == {:ok, 0xF800}
      assert module.normalize({:rgb565, 0x07E0}) == {:ok, 0x07E0}
      assert module.normalize({:rgb888, 0x0000FF}) == {:ok, 0x001F}
      assert module.normalize(:unknown_color) == {:error, {:invalid_color, :unknown_color}}
      assert module.normalize(-1) == {:error, {:invalid_color, -1}}
      assert module.color565(255, 0, 0) == 0xF800
      assert module.color888(255, 0, 0) == 0xFF0000
      assert module.color16to24(0xF800) == 0xFF0000
      assert module.color24to16(0xFF0000) == 0xF800
      assert module.swap565(0x1234) == 0x3412
      assert module.swap565(255, 0, 0) == 0x00F8
      assert module.rgb565_le(0xF800) == <<0x00, 0xF8>>
      assert module.pixels_le([0xF800, 0x07E0, 0x001F]) == <<0, 248, 224, 7, 31, 0>>
    end

    for value <- 0..0xFFFF do
      assert AtomLGFX.Color.color16to24(value) == LovyanGFX.Color.color16to24(value)
      assert AtomLGFX.Color.swap565(value) == LovyanGFX.Color.swap565(value)
    end
  end

  test "text datum names and aliases agree" do
    for module <- @datums, position <- [:top, :middle, :bottom, :baseline] do
      for alignment <- [:left, :center, :right] do
        name = :"#{position}_#{alignment}"
        assert module.normalize(name) == {:ok, name}
      end

      assert module.normalize(:"#{position}_centre") == {:ok, :"#{position}_center"}
      assert module.normalize(:unknown) == {:error, {:invalid_text_datum, :unknown}}
    end
  end

  test "invalid facade inputs are rejected before accessing a device" do
    for module <- @facades do
      assert module.set_rotation(8) == {:error, {:invalid_rotation, 8}}
      assert module.render(:invalid) == {:error, {:invalid_commands, :invalid}}

      assert module.render([], display: :invalid) ==
               {:error, {:invalid_options, [display: :invalid]}}

      assert module.render([{:set_text_datum, :unknown}]) ==
               {:error, {:invalid_text_datum, :unknown}}
    end
  end
end
