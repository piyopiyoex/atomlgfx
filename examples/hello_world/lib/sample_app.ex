# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule SampleApp do
  alias AtomLGFX, as: LGFX

  @sample_board System.get_env("SAMPLE_APP_BOARD", "cores3")

  @display_options (case @sample_board do
                      "cores3" ->
                        [
                          board_preset: :m5stack_cores3,
                          panel_driver: :ili9342c,
                          width: 320,
                          height: 240,
                          offset_rotation: 3,
                          invert: true,
                          readable: false,
                          rgb_order: false,
                          dlen_16bit: false,
                          lcd_freq_write_hz: 20_000_000,
                          lcd_spi_host: :spi2_host,
                          spi_sclk_gpio: 36,
                          spi_mosi_gpio: 37,
                          spi_miso_gpio: -1,
                          lcd_cs_gpio: 3,
                          lcd_dc_gpio: 35,
                          lcd_rst_gpio: -1,
                          touch_driver: :ft6336u,
                          touch_i2c_port: 1,
                          touch_i2c_addr: 0x38,
                          touch_sda_gpio: 12,
                          touch_scl_gpio: 11,
                          touch_bus_shared: false
                        ]

                      "piyopiyo-pcb" ->
                        [
                          panel_driver: :ili9488,
                          width: 320,
                          height: 480,
                          offset_rotation: 0,
                          invert: false,
                          readable: false,
                          rgb_order: false,
                          dlen_16bit: false,
                          lcd_freq_write_hz: 60_000_000,
                          lcd_spi_host: :spi2_host,
                          touch_spi_host: :spi2_host,
                          lcd_bus_shared: true,
                          touch_bus_shared: true,
                          spi_sclk_gpio: 7,
                          spi_mosi_gpio: 9,
                          spi_miso_gpio: 8,
                          lcd_cs_gpio: 43,
                          lcd_dc_gpio: 3,
                          lcd_rst_gpio: 2,
                          touch_driver: :xpt2046,
                          touch_cs_gpio: 44,
                          touch_irq_gpio: -1,
                          touch_spi_freq_hz: 1_000_000
                        ]

                      other ->
                        raise ArgumentError,
                              "SAMPLE_APP_BOARD must be cores3 or piyopiyo-pcb (got #{inspect(other)})"
                    end)

  def start do
    :ok = LGFX.init(@display_options)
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
