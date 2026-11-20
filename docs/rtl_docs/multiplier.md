# multiplier

File: `rtl/multiplier.sv`

Combinational signed multiplier. `W_S` and `W_H` are elaboration parameters. The defaults are the 8-bit prototype. A 16 x 16 multiply is the same module with `W_S=16` and `W_H=16`.

## Parameters

| Parameter | Default | Meaning |
| --- | --- | --- |
| `W_S` | 8 | Width of `a`. In the FIR this is the sample width. |
| `W_H` | 8 | Width of `b`. In the FIR this is the coefficient width. |

The product width is `W_S + W_H`. It is not a separate parameter. Signed `W_S` by `W_H` extremes both fit in that width, including `-(2^(W_S-1)) * -(2^(W_H-1))`.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `a` | input | `W_S` signed | Multiplicand |
| `b` | input | `W_H` signed | Multiplicand |
| `product` | output | `W_S + W_H` signed | `a * b` |

## Behavior

`product` is a continuous assignment of `a * b`. There is no clock, reset, or enable.

For the defaults, the extremes are `-128 * -128 = 16384` and `-128 * 127 = -16256`.

The module has no `` `timescale ``. Icarus Verilog warns about that when the testbench is compiled with the RTL. The testbench timescale is `` `timescale 1ns/1ps ``. The warning does not change the integer product.

## Out of scope for this module

- Pipelining or a registered product
- Accumulation. The prototype MAC is [`mac`](mac.md)
- Q1.15 scaling

## Verification

[tb_multiplier](../tb_docs/tb_multiplier.md) is the default 8 x 8 self-check. [tb_multiplier_cfg](../tb_docs/tb_multiplier_cfg.md) repeats the sign and corner cases at other widths. The expected value is a 64-bit multiply in the testbench, not a copy of the RTL expression width.

```sh
make test-multiplier
make test-multiplier-cfg
make wave-multiplier
```

`make test-multiplier` ends with `ALL MULTIPLIER TESTS PASSED`. Each configuration ends with `ALL MULTIPLIER CFG TESTS PASSED`.
