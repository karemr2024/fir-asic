# mac

File: `rtl/mac.sv`

Time-multiplexed MAC. One cycle multiplies a signed sample by a signed coefficient and, when enabled, adds that product into a signed accumulator. Defaults are `W_S=8`, `W_H=8`, `N=4`.

`mac` instantiates [`multiplier`](multiplier.md) at the same `W_S` and `W_H`. It does not instantiate [`accumulator`](accumulator.md). That block adds an 8-bit value into a 16-bit sum. Two full-scale 8 x 8 products are 32768, which does not fit in signed 16 bits.

## Parameters

| Parameter | Default | Meaning |
| --- | --- | --- |
| `W_S` | 8 | Sample width |
| `W_H` | 8 | Coefficient width |
| `N` | 4 | Tap count used only to size the accumulator |
| `ACC_W` | `W_S + W_H + $clog2(N)` | Accumulator width |

The default is 18 bits at `N=4`, `W_S=8`, `W_H=8`. The earlier prototype used a fixed 32-bit register. 32 bits is still legal as an `ACC_W` override. The slide target of 40 bits is also an override: for `N=64` and 16-bit operands the formula is 38, and 40 is wider than that minimum.

A simulation `$fatal` rejects `N < 1` and any `ACC_W` below the formula. Synthesis ignores `initial` checks. A wider override is accepted. The sum wraps if it leaves the signed `ACC_W` range. It does not saturate.

The product is `W_S + W_H` bits and is sign-extended to `ACC_W` before the add.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset of `acc` |
| `clear` | input | 1 | Synchronous clear of `acc` |
| `en` | input | 1 | Add the current product into `acc` |
| `sample` | input | `W_S` signed | Sample operand |
| `coeff` | input | `W_H` signed | Coefficient operand |
| `product` | output | `W_S+W_H` signed | Current `sample * coeff` |
| `acc` | output | `ACC_W` signed | Running sum of enabled products |

`product` is combinational. `acc` updates only on a rising edge.

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, `acc` becomes 0.
2. Otherwise, if `clear` is 1, `acc` becomes 0.
3. Otherwise, if `en` is 1, `acc` becomes `acc + product`.
4. Otherwise `acc` holds.

`clear` wins over `en`, and `rst` wins over both. Neither one gates the multiplier.

## Current connection

[`fir_datapath`](fir_datapath.md) still instantiates `mac` with defaults and drives a 32-bit `acc` port. Icarus sign-extends the 18-bit sum onto that port and warns about the padding. Existing 4-tap vectors fit in 18 bits, so the numeric results are unchanged. The datapath port width is updated when that module is parameterized.

## Out of scope

- Rounding, truncation, or saturation
- Q1.15
- The controller that pulses `clear` and counts taps

## Verification

[tb_mac](../tb_docs/tb_mac.md) is the default 8-bit, 4-tap self-check. [tb_mac_cfg](../tb_docs/tb_mac_cfg.md) covers the other widths.

```sh
make test-mac
make test-mac-cfg
make wave-mac
```
