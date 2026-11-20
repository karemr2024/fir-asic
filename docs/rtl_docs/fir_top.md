# fir_top

File: `rtl/fir_top.sv`

Four-tap FIR prototype. [`fir_controller`](fir_controller.md) drives `tap_idx`, `mac_clear`, and `mac_en` on [`fir_datapath`](fir_datapath.md). Both blocks share `clk` and synchronous `rst`.

Samples and coefficients are loaded from outside. This module does not stream input samples, scale the accumulator, or choose the tap count.

`tap_idx`, `mac_clear`, and `mac_en` are outputs as well as the wires between the blocks, so a test can see the sequence the datapath receives. `acc` on this top is still declared 32 bits. `fir_datapath` now uses the 18-bit default, and Icarus sign-extends that sum onto this port. The existing vectors fit in 18 bits. The warning goes away when this top takes `ACC_W`.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of the controller and the datapath |
| `start` | input | 1 | Accepted only while the controller is idle |
| `busy` | output | 1 | High from CLEAR through the done pulse |
| `done` | output | 1 | One-cycle pulse after tap 3 is accumulated |
| `sample_en`, `sample_in` | input | 1, 8 signed | Shift a sample into tap 0 |
| `coeff_we`, `coeff_addr`, `coeff_in` | input | 1, 2, 8 signed | Write one coefficient |
| `tap_idx` | output | 2 | Shared memory read index |
| `mac_clear` | output | 1 | High for the CLEAR cycle |
| `mac_en` | output | 1 | High for each of the four MAC cycles |
| `acc` | output | 32 signed | MAC sum |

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

`done` is low on the cycle that presents tap 3. It is high only after the edge that adds that tap. There are four cycles of `mac_en`, one per tap, in order 0, 1, 2, 3.

A second `start` after a reload uses the same clear, so the new sum does not include the previous 20.

## Out of scope for this module

- Output scaling, rounding, and saturation
- A sample-streaming or coefficient-streaming FSM
- Parameterized tap count or word width
- Q1.15

## Verification

[tb_fir_top](../tb_docs/tb_fir_top.md) is self-checking.

```sh
make test-fir-top
make wave-fir-top
```

A passing run ends with `ALL FIR TOP TESTS PASSED`. Icarus warns that the RTL modules have no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
