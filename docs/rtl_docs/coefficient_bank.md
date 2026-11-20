# coefficient_bank

File: `rtl/coefficient_bank.sv`

Coefficient storage with a separate write port and a combinational read port. Defaults are `N=4` and `W_H=8`. `N=64` and `W_H=16` is the same module. Loading an impulse response and walking taps during a dot product use different addresses.

`coeff_out` is combinational, same as `sample_out` on [`sample_history`](sample_history.md). The controller can walk `tap_idx` while `coeff_we` stays low, and the stored coefficients do not change.

## Parameters

| Parameter | Default | Meaning |
| --- | --- | --- |
| `N` | 4 | Entry count. Must be at least 1 |
| `W_H` | 8 | Signed coefficient width |

`ADDR_W` is a localparam, `(N <= 1) ? 1 : $clog2(N)`. It is not a separate override. Codes at or above `N` read as 0, and a write to those codes is ignored. That matters when `N` is not a power of two, because the address is wider than the set of entries.

The storage is `N` flops. It is not a memory macro.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of every coefficient |
| `coeff_we` | input | 1 | Write `coeff_in` to `coeff_addr` |
| `coeff_addr` | input | `ADDR_W` | Coefficient to write |
| `coeff_in` | input | `W_H` signed | New coefficient |
| `tap_idx` | input | `ADDR_W` | Coefficient to present |
| `coeff_out` | output | `W_H` signed | Selected coefficient, or 0 if `tap_idx >= N` |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, every coefficient becomes 0.
2. Otherwise, if `coeff_we` is 1 and `coeff_addr < N`, that entry becomes `coeff_in`. Other entries hold.
3. Otherwise every entry holds.

Reset wins over `coeff_we`. A write is visible on `coeff_out` after the capturing edge, not before it. Changing `tap_idx` does not write and does not wait for a clock.

## Out of scope

- Sample storage
- The counter that generates `tap_idx`
- The MAC. [`fir_datapath`](fir_datapath.md) connects `coeff_out` to `mac.coeff`

## Verification

[tb_coefficient_bank](../tb_docs/tb_coefficient_bank.md) is the default 4-entry, 8-bit self-check. [tb_coefficient_bank_cfg](../tb_docs/tb_coefficient_bank_cfg.md) covers the other depths, including `N=6`.

```sh
make test-coefficient-bank
make test-coefficient-bank-cfg
make wave-coefficient-bank
```

Icarus warns that this module has no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
