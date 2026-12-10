# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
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
end
