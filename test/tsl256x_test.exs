defmodule TSL256XTest do
  use ExUnit.Case, async: false

  alias TSL256X.FakeI2C
  alias TSL256X.TPackage

  @gain_1x_101ms 0x01
  @manual_timing 0x03

  setup do
    on_exit(fn -> Application.delete_env(:circuits_i2c, :default_backend) end)
  end

  describe "start/1" do
    test "returns an error when no device answers" do
      FakeI2C.use(FakeI2C.registers(), answer: false, owner: self())

      assert {:error, _reason} = TSL256X.start("i2c-fake")
    end

    test "closes the bus when no device answers" do
      FakeI2C.use(FakeI2C.registers(), answer: false, owner: self())

      TSL256X.start("i2c-fake")

      assert_received {:fake_i2c, :closed}
    end

    test "closes the bus for an unknown device" do
      FakeI2C.use(FakeI2C.registers(id: 0xF0), owner: self())

      assert {:error, :unknown_device} = TSL256X.start("i2c-fake")
      assert_received {:fake_i2c, :closed}
    end
  end

  describe "start/2 with an address" do
    test "talks to the sensor on the given address" do
      FakeI2C.use(FakeI2C.registers(ch0: 1000, ch1: 200), address: 0x39)

      assert {:ok, sensor} = TSL256X.start("i2c-fake", address: 0x39)
      assert TSL256X.lux(sensor) == TPackage.calculate_lux(0, 2, 1000, 200)
    end

    test "uses 0x29 by default" do
      FakeI2C.use(FakeI2C.registers(), address: 0x39)

      assert {:error, _reason} = TSL256X.start("i2c-fake")
    end

    test "only accepts the addresses the sensor can have" do
      FakeI2C.use(FakeI2C.registers())

      assert TSL256X.start("i2c-fake", address: 0x23) == {:error, :invalid_address}
    end

    test "still accepts the retries as second argument" do
      FakeI2C.use(FakeI2C.registers())

      assert {:ok, _sensor} = TSL256X.start("i2c-fake", 3)
    end
  end

  describe "stop/1" do
    test "disables the sensor and closes the bus" do
      FakeI2C.use(FakeI2C.registers(), owner: self())
      {:ok, sensor} = TSL256X.start("i2c-fake")

      assert TSL256X.stop(sensor) == :ok
      assert_received {:fake_i2c, :write, <<0x80, 0x00>>}
      assert_received {:fake_i2c, :closed}
    end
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

    test "returns an error in manual integration mode" do
      sensor = start_sensor(timing: @manual_timing, ch0: 1000, ch1: 200)

      assert TSL256X.lux(sensor) == {:error, :manual_integration}
    end

    test "returns an error when a channel is saturated at 402 ms" do
      assert start_sensor(ch0: 65_535, ch1: 200) |> TSL256X.lux() == {:error, :saturated}
      assert start_sensor(ch0: 1000, ch1: 65_535) |> TSL256X.lux() == {:error, :saturated}
    end

    test "returns an error when a channel is saturated at 101 ms" do
      sensor = start_sensor(timing: @gain_1x_101ms, ch0: 37_177, ch1: 200)

      assert TSL256X.lux(sensor) == {:error, :saturated}
    end

    test "returns an error when the bus fails" do
      sensor = start_sensor(ch0: 1000)
      FakeI2C.use(FakeI2C.registers(), answer: false)
      {:ok, dead_bus} = Circuits.I2C.open("i2c-fake")

      assert {:error, _reason} = TSL256X.lux(%{sensor | bus_ref: dead_bus})
    end
  end

  describe "enabled?/1" do
    test "is true when powered on" do
      assert start_sensor() |> TSL256X.enabled?()
    end

    test "is false when powered off" do
      refute start_sensor(control: 0x00) |> TSL256X.enabled?()
    end

    test "returns an error when the bus fails" do
      sensor = start_sensor()
      FakeI2C.use(FakeI2C.registers(), answer: false)
      {:ok, dead_bus} = Circuits.I2C.open("i2c-fake")

      assert {:error, _reason} = TSL256X.enabled?(%{sensor | bus_ref: dead_bus})
    end
  end

  defp start_sensor(values \\ []) do
    FakeI2C.use(FakeI2C.registers(values))
    {:ok, sensor} = TSL256X.start("i2c-fake")
    sensor
  end
end
