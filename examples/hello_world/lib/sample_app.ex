# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp do
  alias AtomLGFX, as: LGFX

  def start do
    :ok = LGFX.init()
    :ok = LGFX.set_rotation(1)

    :ok =
      LGFX.render([
        {:fill_screen, :black},
        {:set_font, :ascii},
        {:set_text_color, :white},
        {:draw_string, "Hello World!", 16, 16}
      ])

    IO.puts("hello_world: draw complete")
  end
end
