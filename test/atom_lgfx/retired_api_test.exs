# SPDX-FileCopyrightText: 2026 piyopiyo.ex contributors
# SPDX-License-Identifier: Apache-2.0

defmodule AtomLGFX.RetiredApiTest do
  use ExUnit.Case, async: true

  test "old handle-free module is no longer available" do
    refute Code.ensure_loaded?(AtomLGFX.LGFX)
  end
end
