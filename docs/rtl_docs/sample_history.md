# sample_history

File: `rtl/sample_history.sv`

Shift-register sample history. Tap 0 is the newest sample. Defaults are `N=4` and `W_S=8`, which is the prototype depth. `N=64` and `W_S=16` is the same module with different parameters.

The read port is combinational. During a dot product the controller can walk `tap_idx` while `sample_en` stays low, and the stored samples do not move. A new sample shifts in only when `sample_en` is 1.

## Parameters

| Parameter | Default | Meaning |
| --- | --- | --- |
| `N` | 4 | Tap count. Must be at least 1 |
| `W_S` | 8 | Signed sample width |

`ADDR_W` is a localparam, `(N <= 1) ? 1 : $clog2(N)`. It is not a separate override. For a power-of-two `N` every address is a tap. For other counts the address is still wide enough for `N-1`, and codes at or above `N` read as 0. They are not storage locations.

The storage is `N` flops and a mux. It is not a memory macro.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of every tap |
| `sample_en` | input | 1 | Shift `sample_in` into tap 0 |
| `sample_in` | input | `W_S` signed | New sample |
| `tap_idx` | input | `ADDR_W` | Tap to present. 0 is newest |
| `sample_out` | output | `W_S` signed | Selected tap, or 0 if `tap_idx >= N` |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, every tap becomes 0.
2. Otherwise, if `sample_en` is 1, tap `i` takes the previous value of tap `i-1`, and tap 0 takes `sample_in`. The previous last tap is dropped.
3. Otherwise every tap holds.

Reset wins over `sample_en`. Both are synchronous. Changing `tap_idx` does not shift the history and does not wait for a clock.

## Out of scope

- Coefficient storage
- The counter that generates `tap_idx`
- The MAC. [`fir_datapath`](fir_datapath.md) connects `sample_out` to `mac.sample`

## Verification

[tb_sample_history](../tb_docs/tb_sample_history.md) is the default 4-tap, 8-bit self-check. [tb_sample_history_cfg](../tb_docs/tb_sample_history_cfg.md) covers the other depths, including `N=6`.

```sh
make test-sample-history
make test-sample-history-cfg
make wave-sample-history
```

Icarus warns that this module has no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
