defmodule TSL256X.FakeI2C do
  @moduledoc false

  @behaviour Circuits.I2C.Backend

  import Bitwise

  defstruct registers: <<>>

  @doc """
  Returns the backend to put in `:circuits_i2c, :default_backend`, holding the
  sensor's 16 registers, as the device would return them byte by byte.
  """
  def backend(registers) when byte_size(registers) == 16 do
    {__MODULE__, registers: registers}
  end

  @impl Circuits.I2C.Backend
  def bus_names(_options), do: ["i2c-fake"]

  @impl Circuits.I2C.Backend
  def open(_bus_name, options) do
    {:ok, %__MODULE__{registers: Keyword.fetch!(options, :registers)}}
  end

  @impl Circuits.I2C.Backend
  def info, do: %{name: __MODULE__}

  defimpl Circuits.I2C.Bus do
    def flags(_bus), do: []

    def read(_bus, _address, _count, _options), do: {:error, :not_supported}

    def write(_bus, _address, _data, _options), do: :ok

    def write_read(bus, _address, <<command>>, count, _options) do
      {:ok, binary_part(bus.registers, band(command, 0x0F), count)}
    end

    def close(_bus), do: :ok
  end
end
