# fir_top

File: `rtl/fir_top.sv`

[`fir_controller`](fir_controller.md) drives `tap_idx`, `mac_clear`, and `mac_en` on [`fir_datapath`](fir_datapath.md). Both blocks share `clk` and synchronous `rst`. The same `N`, `W_S`, `W_H`, and `ACC_W` are passed to both, so the address width and the accumulator width cannot drift between them.

Samples and coefficients are loaded from outside. This module does not stream input samples or scale the accumulator.

`tap_idx`, `mac_clear`, and `mac_en` are outputs as well as the wires between the blocks, so a test can see the sequence the datapath receives.

## Parameters

Set these on the instance. They are fixed at elaboration. There is no runtime mode that changes `N` or the widths.

| Parameter | Default | Meaning |
| --- | --- | --- |
| `N` | 4 | Tap count. Must be at least 1 |
| `W_S` | 8 | Signed sample width |
| `W_H` | 8 | Signed coefficient width |
| `ACC_W` | `W_S + W_H + $clog2(N)` | Accumulator width |

`ADDR_W` is not a port parameter. Every block computes `(N <= 1) ? 1 : $clog2(N)`. The controller stops at tap `N-1`. Memories ignore an address at or above `N`, which is how a non-power-of-two `N` avoids an out-of-range access.

The product width is `W_S + W_H`. The default accumulator is wide enough for `N` full-scale products. At the defaults that is 18 bits. The earlier prototype used a fixed 32-bit sum; 32 is still a legal override, and the existing vectors fit in 18. For `N=64` and 16-bit operands the formula is 38. The 40-bit width in the slides is a wider override, not the formula.

A simulation check in `mac` rejects `ACC_W` below the formula. Synthesis ignores that `initial` block, so a too-narrow override has to be caught in simulation.

```systemverilog
fir_top #(
    .N(64),
    .W_S(16),
    .W_H(16),
    .ACC_W(40)
) u_fir (/* ports */);
```

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of the controller and the datapath |
| `start` | input | 1 | Accepted only while the controller is idle |
| `busy` | output | 1 | High from CLEAR through the done pulse |
| `done` | output | 1 | One-cycle pulse after tap `N-1` is accumulated |
| `sample_en`, `sample_in` | input | 1, `W_S` signed | Shift a sample into tap 0 |
| `coeff_we`, `coeff_addr`, `coeff_in` | input | 1, `ADDR_W`, `W_H` signed | Write one coefficient |
| `tap_idx` | output | `ADDR_W` | Shared memory read index |
| `mac_clear` | output | 1 | High for the CLEAR cycle |
| `mac_en` | output | 1 | High for each MAC cycle |
| `acc` | output | `ACC_W` signed | MAC sum |

## Clock-cycle sequence

Load \(h[j]\) at address \(j\) and shift samples in time order while idle, with `start` low. One rising edge with `start` high then runs:

| Cycle visible after the edge | Control | `acc` on the positive example \(h=[1,2,3,4]\), \(s=[1,2,3,4]\) |
| --- | --- | --- |
| Enter CLEAR | `mac_clear` 1, `mac_en` 0, `done` 0 | Still the previous sum. The clear is sampled on the next edge. |
| Enter MAC tap 0 | `mac_en` 1, tap 0 | 0. The clear has happened. Tap 0 is not added yet. |
| Enter MAC tap 1 | tap 1 | 4. Tap 0 was \(4 \times 1\). |
| Enter MAC tap 2 | tap 2 | 10. Added \(3 \times 2\). |
| Enter MAC tap 3 | tap 3, `done` 0 | 16. Added \(2 \times 3\). |
| Enter DONE | `done` 1, `mac_en` 0, tap 0 | 20. Added \(1 \times 4\). |
| Enter IDLE | `busy` 0, `done` 0 | 20. The sum holds. |

The table is the default `N=4`. For any other `N`, `done` is low on the cycle that presents tap `N-1` and high only after the edge that adds that tap. There are `N` cycles of `mac_en`, in order 0 through `N-1`.

A second `start` after a reload uses the same clear, so the new sum does not include the previous 20.

## Out of scope for this module

- Output scaling, rounding, and saturation
- A sample-streaming or coefficient-streaming FSM
- Q1.15

## Verification

[tb_fir_top](../tb_docs/tb_fir_top.md) is self-checking.

```sh
make test-fir-top
make test-fir-top-cfg
make wave-fir-top
```

[tb_fir_top_cfg](../tb_docs/tb_fir_top_cfg.md) checks the required widths, `N=6`, and `ACC_W=40`.

A passing run ends with `ALL FIR TOP TESTS PASSED`. Icarus warns that the RTL modules have no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
