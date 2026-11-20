# tb_multiplier_cfg

File: `tb/tb_multiplier_cfg.sv`

Parameterized self-check for [`multiplier`](../rtl_docs/multiplier.md). `W_S` and `W_H` default to 8. Makefile wrappers in `build/` instantiate other widths and are not source files.

The expected product is `longint'(a) * longint'(b)`. The compare is against that 64-bit value, so a truncated RTL product fails.

## Run

```sh
make test-multiplier-w8
make test-multiplier-w16
make test-multiplier-w8x16
make test-multiplier-cfg
```

`test-multiplier-cfg` runs all three. The dump for a run is `build/multiplier_cfg.vcd`.

## Cases

Each configuration checks:

| Operands | Why |
| --- | --- |
| 5 * 3, 5 * -2, -4 * -3 | Small positive and negative products |
| 0 * maximum `b` | Zero |
| maximum * maximum | Largest positive same-sign corner below the power-of-two extreme |
| minimum * minimum | Positive full-scale extreme |
| minimum * maximum, and the swap | Negative full-scale extremes |

Widths are fixed for a run. This bench does not accumulate.
