## v0.1.3

* `start/2` takes an `address:` option for sensors on `0x39` or `0x49`; an integer second argument still means retries
* Fix `start/1` raising when no device answers; it now returns `{:error, reason}` and closes the bus
* Fix `stop/1` always crashing with a `FunctionClauseError`
* `enable/1` and `disable/1` return `{:error, reason}` on an I2C failure instead of raising, as their spec says
* Fix `enabled?/1` crashing with a `CaseClauseError` on an I2C failure; it now returns `{:error, reason}`
* `lux/1` returns `{:error, :manual_integration}` in manual timing mode instead of `3`
* `lux/1` returns `{:error, :saturated}` when a channel is at its maximum count, instead of a meaningless lux value
* Fix reading the interrupt thresholds, which always crashed; they now return `{:ok, value}`
* Fix setting the interrupt persistence cycles, which kept the old bits
* Only accept interrupt thresholds that fit in 16 bits
* Correct the `@spec`s of `gain/1` and `lux/1`, and the module documentation

## v0.1.2

* Fix `lux/1` reading the channel words high byte first; the TSL256x sends the low byte first, so lux values were wrong
* Fix the T package coefficient B7T (`0x0018`, was `0x008`), which gave too-low lux for a channel ratio between 0.80 and 1.30
* Add tests with a fake I2C backend

## v0.1.1

* Update circuits_i2c to ~> 2.1 (was ~> 2.0.6)
* Bump dev/docs dependencies: ex_doc, earmark_parser, elixir_make, makeup, makeup_elixir, makeup_erlang, nimble_parsec
* Fix deprecated `:preferred_cli_env` usage in mix.exs
* Add usage-rules.md

## v0.1.0

Initial release to HEX.
