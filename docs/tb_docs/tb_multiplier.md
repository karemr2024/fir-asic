# tb_multiplier

File: `tb/tb_multiplier.sv`

Self-checking test for the default [`multiplier`](../rtl_docs/multiplier.md), `W_S=8` and `W_H=8`. Each case drives `a` and `b`, waits 1 ns, and `$fatal`s if `product` is not the expected signed value. A passing run prints one `PASS` line per case and then `ALL MULTIPLIER TESTS PASSED`.

Other widths are in [tb_multiplier_cfg](tb_multiplier_cfg.md).

This is the pattern later benches should follow. The register and accumulator benches are still smoke tests.

## Run

```sh
make test-multiplier
make wave-multiplier
```

The dump is `build/multiplier.vcd`. `` `timescale `` is `1ns/1ps`. The RTL module itself has no timescale; Icarus prints a warning and the checks still run. The 1 ns settle delay is enough for this continuous assignment.

## Cases

| `a` | `b` | Expected `product` |
| --- | --- | --- |
| 5 | 3 | 15 |
| 5 | -2 | -10 |
| -4 | -3 | 12 |
| 0 | 127 | 0 |
| 127 | 127 | 16129 |
| -128 | -128 | 16384 |
| -128 | 127 | -16256 |

The last three cases are the positive corner and the two products with the largest magnitude. They fit in signed 16 bits. The bench does not sweep the full 8 x 8 space.

`check_product` is an `automatic` task so the expected value cannot be overwritten by a later call before the compare. The compare uses `!==`, so X or Z in `product` fails the case.
