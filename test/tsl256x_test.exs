defmodule TSL256XTest do
  use ExUnit.Case, async: false

  alias TSL256X.FakeI2C
  alias TSL256X.TPackage

  @tsl2561t 0x50
  @gain_1x_402ms 0x02

  setup do
    on_exit(fn -> Application.delete_env(:circuits_i2c, :default_backend) end)
  end

  describe "lux/1" do
    test "reads the channel words low byte first" do
      sensor = start_sensor(ch0: 1000, ch1: 200)

      assert TSL256X.lux(sensor) == TPackage.calculate_lux(0, 2, 1000, 200)
    end

    test "is close to the datasheet formula for a T package at 1x gain" do
      sensor = start_sensor(ch0: 1000, ch1: 200)

      assert TSL256X.lux(sensor) in 375..385
    end
  end

  defp start_sensor(channels) do
    registers =
      <<0x03, @gain_1x_402ms, 0::64, @tsl2561t, 0, channels[:ch0]::little-16,
        channels[:ch1]::little-16>>

    Application.put_env(:circuits_i2c, :default_backend, FakeI2C.backend(registers))
    {:ok, sensor} = TSL256X.start("i2c-fake")
    sensor
  end
end
