# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.Font do
  @moduledoc "フォント識別子の正規化。実際の搭載状況とは区別する。"

  @doc "フォント名を正規化します。"
  def normalize(font) when font in [:ascii, :jp], do: {:ok, font}
  def normalize(font), do: {:error, {:invalid_font, font}}
end
