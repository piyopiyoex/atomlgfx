# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.Facade do
  @moduledoc false

  alias AtomLGFX.{Native, OpenConfig, RenderBatch, TextDatum}

  def init(opts) do
    case OpenConfig.normalize_open_config(opts) do
      {:ok, config} -> normalize_result(Native.init_once(config))
      {:error, _} -> {:error, {:invalid_options, opts}}
    end
  end

  def close, do: normalize_result(Native.close())

  def width, do: ready_call(fn -> Native.width() end)
  def height, do: ready_call(fn -> Native.height() end)
  def rotation, do: ready_call(fn -> Native.rotation() end)
  def display, do: ready_call(fn -> Native.display() end)

  def set_rotation(rotation) when is_integer(rotation) and rotation in 0..7,
    do: ready_call(fn -> Native.set_rotation(rotation) end)

  def set_rotation(rotation), do: {:error, {:invalid_rotation, rotation}}

  def render(commands, opts) do
    with {:ok, binary} <- prepare_batch(commands, opts) do
      ready_call(fn ->
        if commands == [], do: :ok, else: Native.render_common(binary)
      end)
    end
  end

  @doc false
  def prepare_batch(commands, opts) do
    with {:ok, display?} <- render_options(opts),
         {:ok, prepared} <- prepare_commands(commands) do
      encode(prepared, display?)
    end
  end

  @doc false
  def prepare_commands(commands) when is_list(commands) do
    prepare_commands(commands, :screen, [])
  end

  def prepare_commands(commands), do: {:error, {:invalid_commands, commands}}

  defp prepare_commands([], _target, acc), do: {:ok, :lists.reverse(acc)}

  defp prepare_commands([command | rest], target, acc) do
    with :ok <- validate_transfer(command, target),
         {:ok, normalized} <- prepare_command(command) do
      next =
        case command do
          {:target, id} -> id
          _ -> target
        end

      prepare_commands(rest, next, [normalized | acc])
    end
  end

  defp prepare_commands(invalid, _target, _acc), do: {:error, {:invalid_commands, invalid}}

  defp validate_transfer(command, target)
       when is_tuple(command) and tuple_size(command) >= 2 and
              elem(command, 0) in [:push_sprite, :push_rotate_zoom] do
    id = elem(command, 1)

    cond do
      not (is_integer(id) and id in 1..254) -> {:error, {:invalid_sprite_transfer, id}}
      id == target -> {:error, {:invalid_sprite_transfer, id}}
      true -> :ok
    end
  end

  defp validate_transfer({:delete_sprite, id}, target) do
    cond do
      not (is_integer(id) and id in 1..254) -> {:error, {:invalid_target, id}}
      id == target -> {:error, {:sprite_in_use, id}}
      true -> :ok
    end
  end

  defp validate_transfer(command, _target)
       when is_tuple(command) and tuple_size(command) in [4, 5] and
              elem(command, 0) == :create_sprite do
    id = elem(command, 1)
    if is_integer(id) and id in 1..254, do: :ok, else: {:error, {:invalid_target, id}}
  end

  defp validate_transfer(_command, _target), do: :ok

  defp prepare_command({:display}), do: {:ok, :display}

  defp prepare_command({:target, :screen}), do: {:ok, {:target, 0}}

  defp prepare_command({:target, id}) when is_integer(id) and id in 1..254,
    do: {:ok, {:target, id}}

  defp prepare_command({:target, id}), do: {:error, {:invalid_target, id}}

  defp prepare_command({:set_text_datum, datum}) do
    with {:ok, canonical} <- TextDatum.normalize(datum), do: {:ok, {:set_text_datum, canonical}}
  end

  defp prepare_command({:set_font, font}) do
    with {:ok, canonical} <- AtomLGFX.Font.normalize(font),
         do: {:ok, {:set_font, canonical}}
  end

  defp prepare_command({:set_text_size, size} = command) do
    if valid_text_scale?(size), do: {:ok, command}, else: {:error, {:invalid_command, command}}
  end

  defp prepare_command({:set_text_size, sx, sy} = command) do
    if valid_text_scale?(sx) and valid_text_scale?(sy),
      do: {:ok, command},
      else: {:error, {:invalid_command, command}}
  end

  defp prepare_command({:draw_string, text, _x, _y} = command) when is_binary(text),
    do: validate_text(command, text, false)

  # Retain the old argument order accepted by Command.normalize_one/1.
  defp prepare_command({:draw_string, _x, _y, text} = command) when is_binary(text),
    do: validate_text(command, text, false)

  defp prepare_command({op, text} = command) when op in [:print, :println],
    do: validate_text(command, text, true)

  # The scalar wire format uses float32. Limit common transforms to practical
  # ranges; legacy pre-encoded and high-speed list paths remain unchanged.
  defp prepare_command({:push_rotate_zoom, _id, _x, _y, angle, zoom} = command),
    do: validate_transform(command, angle, zoom, zoom)

  defp prepare_command({:push_rotate_zoom, _id, _x, _y, angle, sx, sy} = command),
    do: validate_transform(command, angle, sx, sy)

  defp prepare_command({:push_rotate_zoom, _id, _x, _y, angle, sx, sy, _key} = command),
    do: validate_transform(command, angle, sx, sy)

  defp prepare_command({:create_sprite, id, w, h} = command) do
    if is_integer(w) and w in 1..32767 and is_integer(h) and h in 1..32767,
      do: {:ok, {:create_sprite, id, w, h, 16}},
      else: {:error, {:invalid_command, command}}
  end

  defp prepare_command(command), do: {:ok, command}

  defp validate_text(command, text, allow_empty?) do
    if is_binary(text) and (allow_empty? or byte_size(text) > 0) and
         byte_size(text) <= 65535 and :binary.match(text, <<0>>) == :nomatch do
      {:ok, command}
    else
      {:error, {:invalid_command, command}}
    end
  end

  defp validate_transform(command, angle, sx, sy) do
    if is_number(angle) and angle >= -360 and angle <= 360 and
         valid_transform_scale?(sx) and valid_transform_scale?(sy) do
      {:ok, command}
    else
      {:error, {:invalid_command, command}}
    end
  end

  defp valid_transform_scale?(scale) do
    is_number(scale) and scale >= 1 / 1024 and scale <= 65535 / 1024
  end

  defp valid_text_scale?(scale) do
    is_number(scale) and scale >= 1 / 1024 and scale <= 65535 / 1024
  end

  defp render_options([]), do: {:ok, true}

  defp render_options(display: value) when is_boolean(value),
    do: {:ok, value}

  defp render_options(opts), do: {:error, {:invalid_options, opts}}

  # Legacy batch defaults remain unchanged. Common render appends a final
  # presentation only when a nonempty list does not already end in :display.
  defp encode([], _display?), do: {:ok, <<>>}

  defp encode(commands, display?) do
    commands =
      if display? and commands != [] and :lists.last(commands) != :display,
        do: commands ++ [:display],
        else: commands

    case RenderBatch.encode(commands, display: false) do
      {:ok, _} = result -> result
      {:error, {:bad_render_command, command}} -> {:error, {:invalid_command, command}}
      {:error, {:bad_render_color, color}} -> {:error, {:invalid_color, color}}
      {:error, {:bad_text_datum, datum}} -> {:error, {:invalid_text_datum, datum}}
      {:error, {:bad_render_target, id}} -> {:error, {:invalid_target, id}}
      {:error, reason} -> {:error, {:native_error, reason}}
    end
  end

  defp ready_call(fun) do
    case Native.initialized?() do
      true -> normalize_result(fun.())
      false -> {:error, :not_initialized}
      other -> normalize_result(other)
    end
  end

  defp normalize_result(:ok), do: :ok
  defp normalize_result(value) when is_integer(value), do: value

  defp normalize_result({:error, reason} = error)
       when reason in [:not_initialized, :already_initialized, :resource_busy, :out_of_memory],
       do: error

  defp normalize_result({:error, {kind, _}} = error)
       when kind in [
              :sprite_not_found,
              :sprite_already_exists,
              :sprite_in_use,
              :invalid_sprite_transfer,
              :unsupported_font,
              :unsupported_operation,
              :native_error
            ],
       do: error

  defp normalize_result({:error, 0x101}), do: {:error, :out_of_memory}

  defp normalize_result({:error, 0x103}) do
    case Native.initialized?() do
      false -> {:error, :not_initialized}
      _ -> {:error, {:native_error, 0x103}}
    end
  end

  defp normalize_result({:error, reason}), do: {:error, {:native_error, reason}}
  defp normalize_result(other), do: {:error, {:native_error, other}}
end
