# fir_datapath

File: `rtl/fir_datapath.sv`

Manually controlled datapath. It connects [`sample_history`](sample_history.md), [`coefficient_bank`](coefficient_bank.md), and [`mac`](mac.md) and passes `N`, `W_S`, `W_H`, and `ACC_W` through explicitly. There is no controller in this module. The testbench presents every load, clear, enable, and tap index.

Defaults are `N=4`, `W_S=8`, `W_H=8`, and `ACC_W = W_S + W_H + $clog2(N)` (18). `ADDR_W` is the same localparam as the memories, `(N <= 1) ? 1 : $clog2(N)`. A wider `ACC_W` is legal. A narrower one is rejected by `mac` at simulation time. This module does not scale or saturate the accumulator.

`fir_top` still declares a 32-bit `acc` port. Icarus sign-extends this 18-bit sum onto that port and warns about the padding until `fir_top` is parameterized. The existing 4-tap vectors fit in 18 bits.

## Connections

`tap_idx` drives both memories. Their combinational read ports drive the MAC:

- `sample_history.sample_out` → `mac.sample`
- `coefficient_bank.coeff_out` → `mac.coeff`

`sample_out`, `coeff_out`, `product`, and `acc` are the submodule ports brought out for checking. They are not extra registers.

One `rst` clears the sample history, the coefficient bank, and the MAC sum together.

| Top-level port | Connects to |
| --- | --- |
| `sample_en`, `sample_in` | `sample_history` |
| `coeff_we`, `coeff_addr`, `coeff_in` | `coefficient_bank` write port |
| `tap_idx` | `sample_history.tap_idx` and `coefficient_bank.tap_idx` |
| `mac_clear` | `mac.clear` |
| `mac_en` | `mac.en` |
| `sample_out` | `sample_history.sample_out` |
| `coeff_out` | `coefficient_bank.coeff_out` |
| `product`, `acc` | `mac` |

`coeff_addr` is only the write address. A coefficient load does not change which tap is presented.

## Clock-cycle behavior

Reads are combinational. Writes and the accumulator update on the rising edge.

1. If `rst` is 1, every sample, every coefficient, and `acc` become 0. Reset wins over `sample_en`, `coeff_we`, and `mac_en`.
2. If `coeff_we` is 1, `coeff_in` is written to `coeff_addr`. The other coefficients hold. The history does not move unless `sample_en` is also 1.
3. If `sample_en` is 1, `sample_in` shifts into tap 0. Tap 0 is the newest sample.
4. If `mac_clear` is 1, `acc` becomes 0. Inside `mac`, clear wins over `mac_en`.
5. If `mac_en` is 1 and clear is low, `acc` adds the current product. The product is the sample and coefficient selected by the current `tap_idx`.

During a dot product the testbench holds `sample_en` and `coeff_we` low, then walks `tap_idx` from 0 to 3 for one accumulate per cycle. The stored samples and coefficients stay put while the index changes.

## Out of scope for this module

- An FSM, tap counter, or start / done / busy interface. [`fir_top`](fir_top.md) instantiates [`fir_controller`](fir_controller.md) outside this module.
- Output scaling, rounding, and saturation
- 64 taps or 16-bit data
- Q1.15

## Verification

[tb_fir_datapath](../tb_docs/tb_fir_datapath.md) is self-checking.

```sh
make test-fir-datapath
make wave-fir-datapath
```

A passing run ends with `ALL FIR DATAPATH TESTS PASSED`. Icarus warns that the RTL modules have no timescale. The testbench supplies `` `timescale 1ns/1ps ``. The warning is not a functional failure.
