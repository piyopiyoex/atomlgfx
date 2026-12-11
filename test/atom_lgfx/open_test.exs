# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.OpenTest do
  use ExUnit.Case, async: true

  test "open stores normalized config for the creating process" do
    assert {:ok, handle} =
             AtomLGFX.open(
               panel_driver: :ili9488,
               width: 320,
               height: 480
             )

    assert is_reference(handle)
    assert {:ok, config} = AtomLGFX.get_open_config(handle)
    assert config[:panel_driver] == :ili9488
    assert config[:width] == 320
    assert config[:height] == 480
  end

  test "unknown handles do not silently use build defaults" do
    handle = make_ref()

    assert AtomLGFX.get_open_config(handle) == {:error, :invalid_handle}
    assert AtomLGFX.init(handle) == {:error, :invalid_handle}
    assert AtomLGFX.reinit_bus(handle) == {:error, :invalid_handle}
  end

  test "handles are owned by the process that opened them" do
    assert {:ok, handle} = AtomLGFX.open(panel_driver: :ili9488)
    parent = self()

    spawn(fn ->
      send(parent, {:open_config_from_other_process, AtomLGFX.get_open_config(handle)})
      send(parent, {:reinit_bus_from_other_process, AtomLGFX.reinit_bus(handle)})
    end)

    assert_receive {:open_config_from_other_process, {:error, :invalid_handle}}
    assert_receive {:reinit_bus_from_other_process, {:error, :invalid_handle}}
    assert {:ok, config} = AtomLGFX.get_open_config(handle)
    assert config[:panel_driver] == :ili9488
  end

  test "bus reinitialization uses the native path for a local handle" do
    assert {:ok, handle} = AtomLGFX.open()
    assert AtomLGFX.reinit_bus(handle) == :nif_not_loaded
    assert AtomLGFX.Native.reinit_bus() == :nif_not_loaded
  end
end
