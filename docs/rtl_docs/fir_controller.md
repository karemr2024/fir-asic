# fir_controller

File: `rtl/fir_controller.sv`

Synthesizable controller for one convolution of `N` taps. The default is `N=4`. [`fir_top`](fir_top.md) wires these outputs to [`fir_datapath`](fir_datapath.md). This module does not load samples or coefficients.

`ADDR_W` is a localparam, `(N <= 1) ? 1 : $clog2(N)`. The MAC state compares `tap` with `N-1`, not with the all-ones code. For `N=6` the address is 3 bits and the last tap is 5. Taps 6 and 7 are not generated.

The FSM is Moore. `tap_idx`, `mac_clear`, `mac_en`, `busy`, and `done` depend on the current state, so they change just after the rising edge and are stable for the rest of the cycle. `fir_datapath` would use them on the next rising edge.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset to IDLE |
| `start` | input | 1 | Level sampled only in IDLE |
| `tap_idx` | output | `ADDR_W` | Tap presented to both memories |
| `mac_clear` | output | 1 | High for the CLEAR cycle |
| `mac_en` | output | 1 | High for each MAC cycle |
| `busy` | output | 1 | High in every state except IDLE |
| `done` | output | 1 | High for the single DONE cycle |

## States

`IDLE`, `CLEAR`, `MAC`, `DONE`. The state encoding is 2 bits and does not grow with `N`. The tap count is `ADDR_W` bits. `tap_idx` is that count, and it is 0 outside MAC.

`start` is ignored in `CLEAR`, `MAC`, and `DONE`. Those three states are busy, including the cycle where `done` is high. A start that is still high when the controller returns to IDLE is accepted on the following rising edge. Back-to-back requests therefore have one idle cycle between them.

Reset forces IDLE and tap 0 on the next rising edge, including when `start` is high.

## Clock-cycle timing

`start` is high at a rising edge in IDLE. The cycles after that edge are:

| Cycle | `tap_idx` | `mac_clear` | `mac_en` | `busy` | `done` | What the datapath does on the edge that ends the cycle |
| --- | --- | --- | --- | --- | --- | --- |
| CLEAR | 0 | 1 | 0 | 1 | 0 | `acc` becomes 0, then MAC begins at tap 0 |
| MAC | 0 | 0 | 1 | 1 | 0 | Accumulate tap 0 |
| MAC | 1 | 0 | 1 | 1 | 0 | Accumulate tap 1 |
| MAC | 2 | 0 | 1 | 1 | 0 | Accumulate tap 2 |
| MAC | 3 | 0 | 1 | 1 | 0 | Accumulate tap 3, then enter DONE |
| DONE | 0 | 0 | 0 | 1 | 1 | Return to IDLE. No accumulation |
| IDLE | 0 | 0 | 0 | 0 | 0 | Accept `start` if it is high |

The table is the default `N=4`. For any other `N` the MAC rows are tap 0 through tap `N-1`, one cycle each. `done` is low during the last tap. It rises only after the edge that samples tap `N-1`, and it stays high for that one DONE cycle. `mac_clear` and `mac_en` are not high in the same cycle.

## Out of scope for this module

- The sample history, coefficient bank, and MAC
- Loading samples or coefficients
- Output scaling
- A registered start or a queue of requests

## Verification

[tb_fir_controller](../tb_docs/tb_fir_controller.md) is self-checking. It does not instantiate the datapath.

```sh
make test-fir-controller
make test-fir-controller-cfg
make wave-fir-controller
```

[tb_fir_controller_cfg](../tb_docs/tb_fir_controller_cfg.md) checks `N=4`, `8`, `16`, `64`, and `6`.

A passing run ends with `ALL FIR CONTROLLER TESTS PASSED`. Icarus warns that this module has no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
