# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp do
  alias AtomLGFX.LGFX

  def start do
    :ok = LGFX.init()
    :ok = LGFX.set_rotation(1)
    :ok = LGFX.fill_screen(:black)
    :ok = LGFX.set_text_color(:white)
    :ok = LGFX.draw_string("Hello World!", 16, 16)
    :ok = LGFX.display()
    IO.puts("hello_world: draw complete")
  end
end
