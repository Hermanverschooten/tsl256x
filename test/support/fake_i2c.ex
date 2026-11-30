defmodule TSL256X.FakeI2C do
  @moduledoc false

  @behaviour Circuits.I2C.Backend

  import Bitwise

  defstruct registers: <<>>, answer: true, owner: nil, address: 0x29

  @doc """
  Returns the backend to put in `:circuits_i2c, :default_backend`, holding the
  sensor's 16 registers, as the device would return them byte by byte.

  Options:

    * `:answer` - `false` makes every transfer fail as if no device is there
    * `:address` - the address the device answers on, defaults to `0x29`
    * `:owner` - pid that receives `{:fake_i2c, :write, data}` for every write and
      `{:fake_i2c, :closed}` when the bus is closed
  """
  def backend(registers, options \\ []) when byte_size(registers) == 16 do
    {__MODULE__, Keyword.put(options, :registers, registers)}
  end

  @doc """
  Puts the fake in place as the default backend.
  """
  def use(registers, options \\ []) do
    Application.put_env(:circuits_i2c, :default_backend, backend(registers, options))
  end

  @doc """
  Builds the 16 sensor registers. Defaults: powered on, 1x gain and 402 ms,
  a TSL2561T, everything else zero.
  """
  def registers(values \\ []) do
    v = &Keyword.get(values, &1, &2)

    <<v.(:control, 0x03), v.(:timing, 0x02), v.(:th_low, 0)::little-16,
      v.(:th_high, 0)::little-16, v.(:int_ctrl, 0), 0, 0, 0, v.(:id, 0x50), 0,
      v.(:ch0, 0)::little-16, v.(:ch1, 0)::little-16>>
  end

  @impl Circuits.I2C.Backend
  def bus_names(_options), do: ["i2c-fake"]

  @impl Circuits.I2C.Backend
  def open(_bus_name, options) do
    {:ok,
     %__MODULE__{
       registers: Keyword.fetch!(options, :registers),
       answer: Keyword.get(options, :answer, true),
       owner: Keyword.get(options, :owner),
       address: Keyword.get(options, :address, 0x29)
     }}
  end

  @impl Circuits.I2C.Backend
  def info, do: %{name: __MODULE__}

  defimpl Circuits.I2C.Bus do
    def flags(_bus), do: []

    def read(_bus, _address, _count, _options), do: {:error, :not_supported}

    def write(%{answer: false}, _address, _data, _options), do: {:error, :i2c_nak}

    def write(%{address: device}, address, _data, _options) when address != device,
      do: {:error, :i2c_nak}

    def write(%{owner: nil}, _address, _data, _options), do: :ok

    def write(%{owner: owner}, _address, data, _options) do
      send(owner, {:fake_i2c, :write, IO.iodata_to_binary(data)})
      :ok
    end

    def write_read(%{answer: false}, _address, _data, _count, _options), do: {:error, :i2c_nak}

    def write_read(%{address: device}, address, _data, _count, _options)
        when address != device,
        do: {:error, :i2c_nak}

    def write_read(bus, _address, <<command>>, count, _options) do
      {:ok, binary_part(bus.registers, band(command, 0x0F), count)}
    end

    def close(%{owner: nil}), do: :ok

    def close(%{owner: owner}) do
      send(owner, {:fake_i2c, :closed})
      :ok
    end
  end
end
