defmodule TSL256X do
  @moduledoc """
  Driver for the TSL256x family of light-to-digital convertors.

  This module supports TSL2560 and 2561 in both T and CS packages.

  """

  defstruct bus_ref: nil, address: 0x29, type: :unknown, rev: 0
  @type t :: %__MODULE__{}

  alias Circuits.I2C
  alias TSL256X.Hardware

  @max_count %{0 => 5047, 1 => 37_177, 2 => 65_535}
  @addresses [0x29, 0x39, 0x49]

  @doc """
  Start the sensor and return a struct for future calls.

  Options:

    * `:address` - the I2C address set by the ADDR SEL pin: `0x29` (to GND, the
      default), `0x39` (floating) or `0x49` (to VDD)
    * `:retries` - I2C retries, defaults to `1`

  For backwards compatibility the retries can also be given as an integer.

  ## Examples
  ```elixir
  iex> TSL256X.start("i2c-1", address: 0x39)
  {:ok, %TSL256X{}}
  ```
  """
  @spec start(String.t(), keyword() | integer()) :: {:ok, t()} | {:error, any()}
  def start(i2c_bus, options \\ [])

  def start(i2c_bus, retries) when is_integer(retries), do: start(i2c_bus, retries: retries)

  def start(i2c_bus, options) when is_list(options) do
    address = Keyword.get(options, :address, 0x29)

    with :ok <- check_address(address),
         {:ok, bus_ref} <- I2C.open(i2c_bus, retries: Keyword.get(options, :retries, 1)) do
      sensor = %__MODULE__{bus_ref: bus_ref, address: address}

      case identify(sensor) do
        {:ok, type, rev} ->
          {:ok, %{sensor | type: type, rev: rev}}

        {:error, reason} ->
          I2C.close(bus_ref)
          {:error, reason}
      end
    end
  end

  defp check_address(address) when address in @addresses, do: :ok
  defp check_address(_address), do: {:error, :invalid_address}

  defp identify(sensor) do
    with :ok <- Hardware.enable(sensor),
         {:ok, type, rev} when type != :unknown <- Hardware.chip_id(sensor) do
      {:ok, type, rev}
    else
      {:ok, :unknown, _rev} -> {:error, :unknown_device}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Stop the light sensor and closes the I2C bus.


  ## Examples
  ```elixir
  iex> TSL256X.stop(sensor)
  :ok
  ```
  """
  @spec stop(t()) :: :ok
  def stop(%__MODULE__{} = sensor) do
    Hardware.disable(sensor)
    I2C.close(sensor.bus_ref)
  end

  @doc "Checks to see if the sensor is currently enabled."
  @spec enabled?(t()) :: boolean() | {:error, any()}
  def enabled?(%__MODULE__{} = sensor), do: Hardware.enabled?(sensor)

  @doc "Enable the sensor"
  @spec enable(t()) :: :ok | {:error, any()}
  def enable(%__MODULE__{} = sensor), do: Hardware.enable(sensor)

  @doc "Disable the sensor"
  @spec disable(t()) :: :ok | {:error, any()}
  def disable(%__MODULE__{} = sensor), do: Hardware.disable(sensor)

  @doc """
  Gets the current `gain` setting from the sensor:

  * 0 - 1X
  * 1 - 16X

  """
  @spec gain(t()) :: 0 | 1 | {:error, any()}
  def gain(%__MODULE__{} = sensor), do: Hardware.gain(sensor)

  @doc """
  Sets the current `gain` setting for the sensor:

  * 0 - 1X
  * 1 - 16X

  """
  @spec gain(t(), 0 | 1) :: :ok | {:error, any()}
  def gain(%__MODULE__{} = sensor, value) when value in [0, 1],
    do: Hardware.gain(sensor, value)

  @doc """
  Gets the current `integration time` from the sensors.

  | value | scale | nominal integration time|
  |-----:|------:|:-----------------------:|
  |0 | 0.034 | 13.7 ms|
  |1 | 0.252 | 101 ms|
  |2 | 1 | 402 ms|
  |3 | -- | N/A|

  When the value is set to 3, manual timing control is used, check the [datasheet](assets/datasheet.pdf) for more information.
  """
  @spec integration_time(t()) :: 0 | 1 | 2 | 3 | {:error, any()}
  def integration_time(%__MODULE__{} = sensor),
    do: Hardware.integration_time(sensor)

  @doc """
  Set the `integration time`, check `integration_time/1` for the possible values.
  """
  @spec integration_time(t(), 0..3) :: :ok | {:error, any()}
  def integration_time(%__MODULE__{} = sensor, value) when value in 0..3,
    do: Hardware.integration_time(sensor, value)

  @doc """
  Calculate the current light strength in lux.

  Returns `{:error, :saturated}` when a channel is at its maximum count for the
  integration time, so the light is too bright to measure with the current gain
  and integration time, and `{:error, :manual_integration}` while the integration
  time is set to manual (`3`).

  ## Example
  ```elixir
     iex> TSL256X.lux(sensor)
     2851
  ```
  """
  @spec lux(t()) :: non_neg_integer() | {:error, any()}
  def lux(%__MODULE__{} = sensor) do
    with {:ok, <<ch0::little-16>>} <- Hardware.broadband(sensor),
         {:ok, <<ch1::little-16>>} <- Hardware.infrared(sensor),
         integ_time when is_integer(integ_time) <- integration_time(sensor),
         :ok <- check_integration(integ_time, ch0, ch1),
         gain when is_integer(gain) <- gain(sensor) do
      package(sensor.type).calculate_lux(gain, integ_time, ch0, ch1)
    end
  end

  defp check_integration(3, _ch0, _ch1), do: {:error, :manual_integration}

  defp check_integration(integ_time, ch0, ch1) do
    max_count = Map.fetch!(@max_count, integ_time)

    if ch0 >= max_count or ch1 >= max_count, do: {:error, :saturated}, else: :ok
  end

  defp package(type) when type in [:TSL2560CS, :TSL2561CS], do: TSL256X.CSPackage
  defp package(type) when type in [:TSL2560T, :TSL2561T], do: TSL256X.TPackage
end
