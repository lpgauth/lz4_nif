# Changelog

## 0.1.0

Initial release.

- `lz4_nif:compress/1`, `lz4_nif:compress/2`, `lz4_nif:uncompress/2`
  exposing the LZ4 block-format codec.
- Vendors upstream `lz4` v1.10.0 (lz4.c + lz4.h, BSD-2-Clause).
- Raw NIF (no rustler, no enif wrapper crate). Dirty CPU scheduler
  dispatch for inputs above 20 KB. Inline path reports its cost
  to the scheduler via `enif_consume_timeslice`, proportional to
  bytes processed (cost model: ~100 bytes/reduction, 4000-reduction
  timeslice — calibrated for LZ4's throughput).
- Build via `c_src/build.sh` with the correct OTP 27+
  `-eval`/`-s init stop` option order.
- CI matrix: OTP 25, 26, 27, 28 in `erlang:${otp}` containers.
- Hex package published with `rebar3_ex_doc` documentation.
