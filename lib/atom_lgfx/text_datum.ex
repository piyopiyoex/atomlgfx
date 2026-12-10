# SPDX-FileCopyrightText: 2026 Masatoshi Nishiguchi
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.TextDatum do
  @moduledoc """
  共通 API の文字基準位置を正規化します。

  LovyanGFX 1.3.0 の textdatum_t を基準とします。数値は共通公開 API
  ではなく、旧 API およびネイティブ境界でのみ扱います。
  """

  @datums %{
    top_left: 0,
    top_center: 1,
    top_right: 2,
    middle_left: 4,
    middle_center: 5,
    middle_right: 6,
    bottom_left: 8,
    bottom_center: 9,
    bottom_right: 10,
    baseline_left: 16,
    baseline_center: 17,
    baseline_right: 18
  }
  @aliases %{
    top_centre: :top_center,
    middle_centre: :middle_center,
    bottom_centre: :bottom_center,
    baseline_centre: :baseline_center
  }

  @doc "共通の文字基準位置名を正規化します。"
  def normalize(datum) when is_atom(datum) do
    canonical = Map.get(@aliases, datum, datum)

    case Map.fetch(@datums, canonical) do
      {:ok, _} -> {:ok, canonical}
      :error -> {:error, {:invalid_text_datum, datum}}
    end
  end

  def normalize(datum), do: {:error, {:invalid_text_datum, datum}}

  @doc false
  def encode(datum) do
    with {:ok, canonical} <- normalize(datum) do
      Map.fetch(@datums, canonical)
    end
  end
end
