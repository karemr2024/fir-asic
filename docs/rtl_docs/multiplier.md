# multiplier

File: `rtl/multiplier.sv`

Combinational signed multiplier for the 8-bit prototype. The proposed multiplier is a 16 x 16 signed multiply with a 32-bit product. This module is not that operator, and it is not yet wired into the Makefile.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `a` | input | 8 signed | Multiplicand |
| `b` | input | 8 signed | Multiplicand |
| `product` | output | 16 signed | `a * b` |

## Behavior

`product` is a continuous assignment of `a * b`. There is no clock, reset, or enable.

Every product of two signed 8-bit values fits in a signed 16-bit result. The extremes are `-128 * -128 = 16384` and `-128 * 127 = -16256`. Signed 16-bit range is -32768..32767, so this width does not overflow. A 16 x 16 multiply will not have that property: the full product is 32 bits, and the proposed accumulator widens further to 40 bits before any output scaling.

The module has no `` `timescale ``. Icarus Verilog warns about that when the testbench is compiled with the RTL. The testbench timescale is `` `timescale 1ns/1ps ``. The warning does not change the integer product.

## Out of scope for this module

- 16 x 16 multiplication
- Pipelining or a registered product
- Accumulation
- Q1.15 scaling

## Verification

[tb_multiplier](../tb_docs/tb_multiplier.md) is self-checking. There is no `make` target yet. Compile and run:

```sh
mkdir -p build
iverilog -g2012 -Wall -s tb_multiplier -o build/multiplier_sim \
    rtl/multiplier.sv tb/tb_multiplier.sv
cd build && vvp multiplier_sim
```

A passing run ends with `ALL MULTIPLIER TESTS PASSED`. The Makefile rule belongs in the commit that adds this block, not in the documentation commit.
