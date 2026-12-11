# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.Compatibility.SpriteTargetTest do
  use ExUnit.Case, async: true

  alias AtomLGFX.{Facade, RenderBatch}

  test "rejects reserved or out of range sprite sources and invalid targets" do
    for id <- [:screen, 0, 255, -1] do
      assert AtomLGFX.render([{:push_sprite, id, 0, 0}]) ==
               {:error, {:invalid_sprite_transfer, id}}
    end

    for id <- [0, 255, -1] do
      assert AtomLGFX.render([{:target, id}]) == {:error, {:invalid_target, id}}
    end
  end

  test "rejects self transfers before drawing any command" do
    for transfer <- [
          {:push_sprite, 254, 0, 0},
          {:push_sprite, 254, 0, 0, :black},
          {:push_rotate_zoom, 254, 0, 0, 45, 1},
          {:push_rotate_zoom, 254, 0, 0, 45, 1, 2, :black}
        ] do
      assert AtomLGFX.render([{:fill_screen, :red}, {:target, 254}, transfer]) ==
               {:error, {:invalid_sprite_transfer, 254}}
    end
  end

  test "numeric transfer coordinates are signed 16 bit integers" do
    for command <- [
          {:push_sprite, 1, 32768, 0},
          {:push_sprite, 1, 0, -32769},
          {:push_rotate_zoom, 1, 0.5, 0, 0, 1}
        ] do
      assert AtomLGFX.render([command]) == {:error, {:invalid_command, command}}
    end
  end

  test "selected target and keyed transfers retain command order and start from screen" do
    commands = [
      {:target, 254},
      {:set_pivot, 0, 0},
      {:push_sprite, 1, -1, 0, :black},
      {:push_rotate_zoom, 1, 0, 0, 0, 1},
      {:target, :screen},
      {:push_sprite, 254, 0, 0}
    ]

    legacy = List.replace_at(commands, 4, {:target, 0})

    assert Facade.prepare_batch(commands, display: false) ==
             RenderBatch.encode(legacy, display: false)

    assert Facade.prepare_batch([{:target, 1}], display: false) ==
             RenderBatch.encode([{:target, 1}], display: false)

    assert Facade.prepare_batch([{:push_sprite, 1, 0, 0}], display: false) ==
             RenderBatch.encode([{:push_sprite, 1, 0, 0}], display: false)
  end
end
