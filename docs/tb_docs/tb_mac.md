# tb_mac

File: `tb/tb_mac.sv`

Self-checking test for [`mac`](../rtl_docs/mac.md). Stimulus changes on the falling edge. One nanosecond after the next rising edge, the bench compares `product` and `acc` with `!==` and `$fatal`s on a mismatch.

## Run

```sh
make test-mac
make wave-mac
```

The dump is `build/mac.vcd`. `` `timescale `` is `1ns/1ps`. Icarus warns that `mac` and `multiplier` have no timescale. The checks do not depend on that warning.

## Sequence

`rst` is held through the first rising edge, and `acc` must be 0. `rst` is then lowered. Each later row is one clock. `product` is `sample * coeff` on every row, including hold, clear, and reset.

| `clear` | `en` | `sample` | `coeff` | `product` | `acc` | What it checks |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 1 | 5 | 3 | 15 | 15 | First product |
| 0 | 1 | 5 | -2 | -10 | 5 | Negative product |
| 0 | 0 | -4 | -3 | 12 | 5 | Hold while the product changes |
| 0 | 1 | -4 | -3 | 12 | 17 | Add the product from the hold cycle |
| 1 | 1 | 6 | 7 | 42 | 0 | `clear` wins over `en` |
| 0 | 1 | -128 | -128 | 16384 | 16384 | Full-scale product |
| 0 | 1 | -128 | -128 | 16384 | 32768 | Sum that does not fit in signed 16 bits |
| 0 | 1 | -128 | 127 | -16256 | 16512 | Sign extension of a negative product |

The final cycle asserts `rst` with `en` set and `sample * coeff = 81`. `product` must stay 81 and `acc` must become 0. `rst` therefore beats `en`, and reset does not gate the multiplier.

The accumulator wire is the default width `8 + 8 + $clog2(4) = 18`. The same numeric expects are used. 32768 fits in signed 18 bits and still does not fit in signed 16 bits. The bench does not sweep every operand pair and does not wrap the 18-bit sum. Other widths are in [tb_mac_cfg](tb_mac_cfg.md).
