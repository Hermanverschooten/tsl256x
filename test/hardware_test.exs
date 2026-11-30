defmodule TSL256X.HardwareTest do
  use ExUnit.Case, async: false

  alias Circuits.I2C
  alias TSL256X.FakeI2C
  alias TSL256X.Hardware

  setup do
    on_exit(fn -> Application.delete_env(:circuits_i2c, :default_backend) end)
  end

  describe "thresholds" do
    test "reads the low threshold as a word, low byte first" do
      bus = open(th_low: 0x1234)

      assert Hardware.threshold_low(bus) == {:ok, 0x1234}
    end

    test "reads the high threshold as a word, low byte first" do
      bus = open(th_high: 0xABCD)

      assert Hardware.threshold_high(bus) == {:ok, 0xABCD}
    end

    test "writes a threshold as a word, low byte first" do
      bus = open()

      assert Hardware.threshold_low(bus, 0x1234) == :ok
      assert_received {:fake_i2c, :write, <<0xA2, 0x34, 0x12>>}
    end

    test "only accepts thresholds that fit in 16 bits" do
      bus = open()

      assert_raise FunctionClauseError, fn -> Hardware.threshold_high(bus, 0x10000) end
    end
  end

  describe "cycles/2" do
    test "replaces the persistence bits and keeps the interrupt mode" do
      bus = open(int_ctrl: 0x1F)

      assert Hardware.cycles(bus, 2) == :ok
      assert_received {:fake_i2c, :write, <<0x86, 0x12>>}
    end
  end

  defp open(values \\ []) do
    FakeI2C.use(FakeI2C.registers(values), owner: self())
    {:ok, bus} = I2C.open("i2c-fake")
    %TSL256X{bus_ref: bus}
  end
end
