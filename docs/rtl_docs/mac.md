# mac

File: `rtl/mac.sv`

8-bit prototype of the time-multiplexed MAC. One cycle multiplies a signed sample by a signed coefficient and, when enabled, adds that product into a 32-bit signed sum. The proposed datapath is a 16 x 16 multiply into a 40-bit accumulator. This module is not that datapath.

`mac` instantiates [`multiplier`](multiplier.md). It does not instantiate [`accumulator`](accumulator.md). That block adds an 8-bit value into a 16-bit sum. A single 8 x 8 product is already 16 bits, and two full-scale products are 32768, which does not fit in signed 16 bits (-32768..32767).

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of `acc` |
| `clear` | input | 1 | Synchronous clear of `acc` |
| `en` | input | 1 | Add the current product into `acc` |
| `sample` | input | 8 signed | Sample operand, `multiplier.a` |
| `coeff` | input | 8 signed | Coefficient operand, `multiplier.b` |
| `product` | output | 16 signed | Current `sample * coeff` |
| `acc` | output | 32 signed | Running sum of enabled products |

`product` is combinational. It changes when the operands change and does not wait for `en` or the clock. `acc` updates only on a rising edge.

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, `acc` becomes 0.
2. Otherwise, if `clear` is 1, `acc` becomes 0.
3. Otherwise, if `en` is 1, `acc` becomes `acc + product`.
4. Otherwise `acc` holds.

The 16-bit product is sign-extended to 32 bits before the add. The sum wraps if it leaves the signed 32-bit range. It does not saturate.

`clear` is the restart before a new dot product. `rst` is the chip reset. `clear` wins over `en`, and `rst` wins over both. Neither one gates the multiplier.

## Width

The largest-magnitude 8 x 8 product is `-128 * -128 = 16384`. Sixty-four of those products sum to 1048576, which fits in signed 32 bits (about ±2.15e9). A longer prototype sum, or a bug that enables the MAC for far more than 64 cycles, can still wrap. The proposed 40-bit accumulator exists for 32-bit products, not because this 32-bit register is the final width.

## Out of scope for this module

- 16 x 16 multiplication and a 40-bit sum
- Sample history, coefficient memory, and address generation. [`fir_datapath`](fir_datapath.md) wires those blocks to this MAC.
- Rounding, truncation, or saturation back to 16 bits
- Q1.15 or any other fractional format
- The controller that pulses `clear` and counts taps

## Verification

[tb_mac](../tb_docs/tb_mac.md) is self-checking.

```sh
make test-mac
make wave-mac
```

A passing run ends with `ALL MAC TESTS PASSED`.
