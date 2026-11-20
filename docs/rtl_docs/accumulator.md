# accumulator

File: `rtl/accumulator.sv`

Signed accumulator for the 8-bit prototype. Each enabled cycle adds an 8-bit signed input to a 16-bit signed running sum. It does not multiply. [`mac`](mac.md) accumulates full products in its own register, sized by `W_S + W_H + $clog2(N)`, and does not instantiate this module. The proposed accumulator is 40 bits wide and saturates only at the output scaler, which does not exist yet.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset |
| `clear` | input | 1 | Synchronous clear of the sum |
| `en` | input | 1 | Add `d` into `acc` this cycle |
| `d` | input | 8 signed | Value to add |
| `acc` | output | 16 signed | Running sum |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, `acc` becomes 0.
2. Otherwise, if `clear` is 1, `acc` becomes 0.
3. Otherwise, if `en` is 1, `acc` becomes `acc + d`.
4. Otherwise `acc` holds.

`d` is sign-extended to 16 bits for the add. The sum is 16 bits wide, so a result outside -32768..32767 wraps. This module does not saturate.

`clear` is the per-sample restart the FIR controller will pulse before a new dot product. `rst` is the chip reset. `clear` wins over `en`, and `rst` wins over both.

## Out of scope for this module

- Multiplying by a coefficient
- A 40-bit sum
- Rounding, truncation, or saturation back to 16 bits
- Q1.15 or any other fractional format

## Verification

[tb_accumulator](../tb_docs/tb_accumulator.md) is a smoke test. It applies a short add, hold, and clear sequence and dumps a waveform. It does not check `acc`.

```sh
make test-accumulator
make wave-accumulator
```
