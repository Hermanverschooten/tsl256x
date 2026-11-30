# TSL256X usage rules

Elixir/Nerves driver for the TSL2560/TSL2561 light-to-digital sensor family, communicating over I2C via `circuits_i2c`.

## Getting a sensor handle

Find the I2C bus name first (the sensor is not opened by module name, it's opened by bus string):

```elixir
Circuits.I2C.detect_devices()
# look for 0x29 (41), 0x39 (57) or 0x49 (73) on one of the returned buses, e.g. "i2c-1"

{:ok, sensor} = TSL256X.start("i2c-1")
```

`TSL256X.start/2` takes the bus name and options `address:` (`0x29`, `0x39` or `0x49`, default `0x29`) and `retries:` (an integer second argument still means retries). It returns `{:ok, %TSL256X{}}` or `{:error, reason}` — it fails if the bus can't be opened or the chip ID doesn't match a known TSL2560/2561 variant. Never construct `%TSL256X{}` by hand; always go through `start/2`.

All other functions take the `%TSL256X{}` struct returned by `start/2`, not the raw bus reference.

## Core API

- `TSL256X.lux/1` — reads both channels and returns the computed lux value as an integer, or `{:error, reason}`: `{:error, :saturated}` when a channel is at its maximum count (too bright for the current gain and integration time), `{:error, :manual_integration}` in manual timing mode, or the I2C error when a register read fails.
- `TSL256X.enable/1`, `TSL256X.disable/1`, `TSL256X.enabled?/1` — power state. They return `{:error, reason}` on an I2C failure, never raise.
- `TSL256X.gain/1` (get) and `TSL256X.gain/2` (set) — `0` = 1x gain, `1` = 16x gain. Only these two values are valid.
- `TSL256X.integration_time/1` (get) and `TSL256X.integration_time/2` (set) — `0`..`3`. `0`/`1`/`2` are fixed nominal integration times (13.7ms/101ms/402ms); `3` means manual timing control (see the datasheet) and is not supported by `lux/1`, which only accepts `0`, `1`, or `2`.
- `TSL256X.stop/1` — disables the sensor and closes the I2C bus. Always call this when done with a sensor to release the bus reference.

## Gotchas

- `lux/1` will not return a lux value while `integration_time/1` is `3` (manual mode); it returns `{:error, :manual_integration}`.
- In very bright light `lux/1` returns `{:error, :saturated}`. Lower the gain (`gain/2` with `0`) or shorten the integration time to measure brighter light; at 1x gain and 402 ms the sensor saturates around 40,000 lux.
- The I2C address defaults to `0x29` (ADDR SEL pin to GND). For a sensor strapped to `0x39` (pin floating) or `0x49` (pin to VDD), pass `address:` to `start/2`; any other address returns `{:error, :invalid_address}`.
- This library targets Nerves/embedded targets with real I2C hardware. The package ships no mock backend; to test code that uses it without hardware, set your own `Circuits.I2C` backend in `:circuits_i2c, :default_backend`.
