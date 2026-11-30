defmodule TSL256X.TPackageTest do
  use ExUnit.Case, async: true

  alias TSL256X.TPackage

  describe "calculate_lux/4" do
    test "uses B7T 0x0018 for a channel ratio between 0.80 and 1.30" do
      assert TPackage.calculate_lux(0, 2, 1000, 1000) == 6
    end
  end
end
