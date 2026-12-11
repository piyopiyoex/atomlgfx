# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp.CommonContract do
  @moduledoc false

  alias AtomLGFX, as: LGFX
  alias AtomLGFX.{BinaryBatch, Color, TextDatum}

  def run(open_options) do
    IO.puts("common_contract start")

    try do
      lifecycle(open_options)
      inputs()
      diagnostics()
      sprites(open_options)
      check(:final_close, LGFX.close(), :ok)
      IO.puts("common_contract ok")
      :ok
    after
      IO.puts("common_contract cleanup=#{inspect(LGFX.close())}")
    end
  end

  defp lifecycle(opts) do
    check(:close_before_init, LGFX.close(), :ok)
    check(:close_again, LGFX.close(), :ok)
    check(:width_before_init, LGFX.width(), {:error, :not_initialized})
    check(:display_before_init, LGFX.display(), {:error, :not_initialized})
    check(:render_before_init, LGFX.render([]), {:error, :not_initialized})
    check(:init, LGFX.init(opts), :ok)
    check(:duplicate_init, LGFX.init(opts), {:error, :already_initialized})
    check(:rotation_zero, LGFX.set_rotation(0), :ok)
    w = LGFX.width()
    h = LGFX.height()
    check(:positive_dimensions, is_integer(w) and is_integer(h) and w > 0 and h > 0, true)
    check(:rotation_query, LGFX.rotation(), 0)
    check(:rotation_one, LGFX.set_rotation(1), :ok)
    check(:rotated_dimensions, {LGFX.width(), LGFX.height()}, {h, w})
    check(:rotated_query, LGFX.rotation(), 1)
    check(:restore_rotation, LGFX.set_rotation(0), :ok)
    check(:restored_dimensions, {LGFX.width(), LGFX.height()}, {w, h})
    check(:empty_render, LGFX.render([]), :ok)
    check(:display, LGFX.display(), :ok)
    check(:close_after_init, LGFX.close(), :ok)
    check(:width_after_close, LGFX.width(), {:error, :not_initialized})
    check(:reinit, LGFX.init(opts), :ok)
    IO.puts("common_contract lifecycle ok viewport=#{w}x#{h}")
  end

  defp inputs do
    check(:bad_commands, LGFX.render(:invalid), {:error, {:invalid_commands, :invalid}})
    opts = [display: true, display: false]
    check(:duplicate_options, LGFX.render([], opts), {:error, {:invalid_options, opts}})

    check(
      :bad_color,
      LGFX.render([{:fill_screen, :unknown}]),
      {:error, {:invalid_color, :unknown}}
    )

    check(
      :bad_datum,
      LGFX.render([{:set_text_datum, 5}]),
      {:error, {:invalid_text_datum, 5}}
    )

    check(:bad_font, LGFX.render([{:set_font, :unknown}]), {:error, {:invalid_font, :unknown}})

    for command <- [
          {:set_text_size, 0.0009},
          {:set_text_size, 63.9999},
          {:create_sprite, 1, 0, 2},
          {:push_rgb565, 0, 0, 2, 1, <<0, 0>>}
        ] do
      check(:invalid_command, LGFX.render([command]), {:error, {:invalid_command, command}})
    end

    check(:min_scale, LGFX.render([{:set_text_size, 1 / 1024}], display: false), :ok)
    check(:max_scale, LGFX.render([{:set_text_size, 65535 / 1024}], display: false), :ok)
    check(:fractional_scale, LGFX.render([{:set_text_size, 1.1, 2.2}], display: false), :ok)
    check(:restore_scale, LGFX.render([{:set_text_size, 1}], display: false), :ok)
    check(:orange, Color.normalize(:orange), {:ok, 0xFDA0})
    check(:purple, Color.normalize(:purple), {:ok, 0x780F})
    check(:pink, Color.normalize(:pink), {:ok, 0xFE19})
    check(:light_grey, Color.normalize(:light_grey), {:ok, 0xD69A})
    check(:centre_alias, TextDatum.normalize(:middle_centre), {:ok, :middle_center})
    IO.puts("common_contract inputs ok")
  end

  # Native を呼ばない診断 API も AtomVM 上で実行する。
  defp diagnostics do
    batch =
      BinaryBatch.batch([
        BinaryBatch.target(0),
        BinaryBatch.fill_rect(0, 0, 2, 2, 0xF800),
        BinaryBatch.fill_rect(2, 0, 2, 2, 0x07E0),
        BinaryBatch.draw_string(0, 0, "OK"),
        BinaryBatch.display()
      ])

    {:ok, summary} = BinaryBatch.summary(batch)
    check(:diagnostic_command_count, summary.command_count, 5)
    check(:diagnostic_scalar_count, summary.scalar_count, 2)
    check(:diagnostic_private_count, summary.render_private_count, 1)
    check(:diagnostic_repeat_count, summary.ops.fill_rect, 2)
    check(:diagnostic_text_count, summary.text_count, 1)
    check(:diagnostic_payload_bytes, summary.dynamic_payload_bytes, 2)
    check(:diagnostic_target_count, summary.target_count, 1)
    check(:diagnostic_display_count, summary.display_count, 1)

    {:ok, diagnosis} = BinaryBatch.diagnose(batch)
    check(:diagnostic_valid, diagnosis.valid?, true)
    {:error, invalid} = BinaryBatch.diagnose(<<>>)
    check(:diagnostic_invalid, invalid.valid?, false)
    check(:diagnostic_empty_batch, invalid.error, :empty_batch)

    {:ok, comparison} = BinaryBatch.compare(batch, batch)
    check(:diagnostic_delta, comparison.delta.command_count, 0)

    {:ok, budget} = BinaryBatch.check_budget(batch, max_command_count: 5)
    check(:diagnostic_budget, budget.ok?, true)

    {:error, {:budget_exceeded, exceeded}} =
      BinaryBatch.check_budget(batch, max_command_count: 4)

    check(:diagnostic_budget_exceeded, exceeded.ok?, false)
    IO.puts("common_contract diagnostics ok")
  end

  defp sprites(opts) do
    for id <- [1, 254] do
      check(:missing_select, LGFX.render([{:target, id}]), {:error, {:sprite_not_found, id}})

      check(
        :missing_push,
        LGFX.render([{:push_sprite, id, 0, 0}]),
        {:error, {:sprite_not_found, id}}
      )

      check(
        :missing_delete,
        LGFX.render([{:delete_sprite, id}]),
        {:error, {:sprite_not_found, id}}
      )

      create = {:create_sprite, id, 16, 16}
      check(:create, LGFX.render([create]), :ok)
      check(:duplicate_sprite, LGFX.render([create]), {:error, {:sprite_already_exists, id}})

      check(
        :delete_selected,
        LGFX.render([{:target, id}, {:delete_sprite, id}]),
        {:error, {:sprite_in_use, id}}
      )

      check(
        :self_transfer,
        LGFX.render([{:target, id}, {:push_sprite, id, 0, 0}]),
        {:error, {:invalid_sprite_transfer, id}}
      )

      check(
        :draw_sprite,
        LGFX.render([{:target, id}, {:fill_screen, :green}], display: false),
        :ok
      )

      # 次の render は画面を対象とするため、直前に選択した ID を削除できる。
      check(:target_reset, LGFX.render([{:delete_sprite, id}]), :ok)
      check(:recreate, LGFX.render([create]), :ok)

      check(
        :push_after_recreate,
        LGFX.render([
          {:target, id},
          {:fill_screen, :green},
          {:target, :screen},
          {:push_sprite, id, 0, 0}
        ]),
        :ok
      )
    end

    # 二つの ID を残したまま終了し、再初期化後に解放されていることを確認する。
    check(:close_with_sprites, LGFX.close(), :ok)
    check(:reinit_after_sprites, LGFX.init(opts), :ok)

    for id <- [1, 254] do
      check(:released_sprite, LGFX.render([{:target, id}]), {:error, {:sprite_not_found, id}})
      check(:reuse_id, LGFX.render([{:create_sprite, id, 16, 16}, {:delete_sprite, id}]), :ok)
    end

    IO.puts("common_contract sprites ok")
  end

  defp check(step, result, expected) do
    if result == expected do
      :ok
    else
      IO.puts(
        "common_contract failed step=#{step} expected=#{inspect(expected)} result=#{inspect(result)}"
      )

      :erlang.error({:common_contract_failed, step})
    end
  end
end
