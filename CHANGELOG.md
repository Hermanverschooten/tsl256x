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
