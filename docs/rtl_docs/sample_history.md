# sample_history

File: `rtl/sample_history.sv`

4-tap sample history for the 8-bit prototype. It stores the last four signed samples and presents one of them to the MAC. Tap 0 is the newest sample. The proposed history is 64 taps of 16-bit samples. This module is not that buffer.

The read port is combinational. During a dot product the controller can walk `tap_idx` from 0 to 3 while `sample_en` stays low, and the stored samples do not move. A new audio sample shifts in only when `sample_en` is 1.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of every tap |
| `sample_en` | input | 1 | Shift `sample_in` into tap 0 |
| `sample_in` | input | 8 signed | New sample |
| `tap_idx` | input | 2 | Tap to present, 0 is newest |
| `sample_out` | output | 8 signed | `taps[tap_idx]` |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, taps 0 through 3 become 0.
2. Otherwise, if `sample_en` is 1, the previous tap 0 moves to tap 1, tap 1 moves to tap 2, tap 2 moves to tap 3, and `sample_in` becomes tap 0. The previous tap 3 is dropped.
3. Otherwise every tap holds.

Reset wins over `sample_en`. Both are synchronous. There is no asynchronous reset.

`sample_out` follows `tap_idx` without waiting for a clock. Changing the index does not shift the history.

The four registers are flops with a 4-to-1 mux on the read port. They are not a memory macro.

## Out of scope for this module

- 64 taps
- 16-bit samples
- Coefficient storage
- The counter that generates `tap_idx`
- The MAC. [`fir_datapath`](fir_datapath.md) connects `sample_out` to `mac.sample`.

## Verification

[tb_sample_history](../tb_docs/tb_sample_history.md) is self-checking.

```sh
make test-sample-history
make wave-sample-history
```

A passing run ends with `ALL SAMPLE HISTORY TESTS PASSED`. Icarus warns that this module has no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
