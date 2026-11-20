# coefficient_bank

File: `rtl/coefficient_bank.sv`

Four-entry coefficient bank for the 8-bit prototype. Each entry is a signed 8-bit register. The write port and the read port are separate, matching the split between loading an impulse response and walking taps during a dot product. The proposed bank is 64 coefficients of 16 bits, loaded from outside the chip. This module is not that memory.

`coeff_out` is combinational, same as `sample_out` on [`sample_history`](sample_history.md). The controller can walk `tap_idx` from 0 to 3 while `coeff_we` stays low, and the stored coefficients do not change.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of every coefficient |
| `coeff_we` | input | 1 | Write `coeff_in` to `coeff_addr` |
| `coeff_addr` | input | 2 | Coefficient to write |
| `coeff_in` | input | 8 signed | New coefficient |
| `tap_idx` | input | 2 | Coefficient to present |
| `coeff_out` | output | 8 signed | `coeffs[tap_idx]` |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, coefficients 0 through 3 become 0.
2. Otherwise, if `coeff_we` is 1, `coeffs[coeff_addr]` captures `coeff_in`. The other three hold.
3. Otherwise every coefficient holds.

Reset wins over `coeff_we`. Both are synchronous. There is no asynchronous reset.

`coeff_out` follows `tap_idx` without waiting for a clock. A write is not visible on `coeff_out` until after the rising edge that captures it. `tap_idx` and `coeff_addr` may differ in the same cycle: the read port can present one coefficient while the write port updates another.

The four registers are flops with a write decoder and a 4-to-1 read mux. They are not a memory macro.

## Out of scope for this module

- 64 coefficients
- 16-bit coefficients
- Sample history
- The counter that generates `tap_idx`
- The MAC. [`fir_datapath`](fir_datapath.md) connects `coeff_out` to `mac.coeff`.
- Q1.15 interpretation of the stored integer

## Verification

[tb_coefficient_bank](../tb_docs/tb_coefficient_bank.md) is self-checking.

```sh
make test-coefficient-bank
make wave-coefficient-bank
```

A passing run ends with `ALL COEFFICIENT BANK TESTS PASSED`. Icarus warns that this module has no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
