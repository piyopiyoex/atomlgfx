# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
#
# SPDX-License-Identifier: Apache-2.0

defmodule HelloWorld.MixProject do
  use Mix.Project

  def project do
    [
      app: :hello_world,
      version: "0.1.0",
      elixir: "~> 1.17",
      atomvm: [start: SampleApp, flash_offset: 0x250000],
      deps: [
        {:atomlgfx, path: "../.."},
        {:exatomvm, github: "atomvm/ExAtomVM"}
      ]
    ]
  end

  def application, do: [extra_applications: []]
end
