# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

# ホストの BEAM で実行する。AtomVM e2cacc99 で確認した未対応関数の回帰を防ぐ。
# すべての AtomVM API や BEAM 命令の互換性を保証する検査ではない。
forbidden = [
  {Keyword, :keys, 1},
  {Keyword, :values, 1},
  {Map, :update, 4},
  {Map, :update!, 3}
]

paths =
  :code.lib_dir(:atomlgfx, :ebin)
  |> to_string()
  |> Path.join("Elixir.AtomLGFX*.beam")
  |> Path.wildcard()

if paths == [] do
  Mix.raise("AtomLGFX の BEAM ファイルが見つかりません。")
end

violations =
  Enum.flat_map(paths, fn path ->
    {:ok, {module, [imports: imports]}} =
      :beam_lib.chunks(String.to_charlist(path), [:imports])

    for {m, f, a} = mfa <- imports, mfa in forbidden do
      "#{inspect(module)} -> #{inspect(m)}.#{f}/#{a}"
    end
  end)
  |> Enum.uniq()
  |> Enum.sort()

if violations == [] do
  IO.puts("AtomVM import check: OK (#{length(paths)} BEAM files)")
else
  Enum.each(violations, &IO.puts(:stderr, &1))
  Mix.raise("既知の AtomVM 未対応関数への参照があります。")
end
