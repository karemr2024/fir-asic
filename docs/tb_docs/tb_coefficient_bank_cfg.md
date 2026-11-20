# tb_coefficient_bank_cfg

File: `tb/tb_coefficient_bank_cfg.sv`

Parameterized self-check for [`coefficient_bank`](../rtl_docs/coefficient_bank.md). The Makefile writes a wrapper under `build/` for each configuration.

## Configurations

| Target | `N` | `W_H` | `ADDR_W` |
| --- | --- | --- | --- |
| `test-coefficient-bank-n4w8` | 4 | 8 | 2 |
| `test-coefficient-bank-n8w8` | 8 | 8 | 3 |
| `test-coefficient-bank-n16w16` | 16 | 16 | 4 |
| `test-coefficient-bank-n64w16` | 64 | 16 | 6 |
| `test-coefficient-bank-n6w8` | 6 | 8 | 3 |

`make test-coefficient-bank-cfg` runs all five.

The expected entries are a software array. Each write checks the old value 1 ns before the capturing edge, then checks every legal tap after the edge. Even addresses get a positive value and odd addresses get the negation. Hold must ignore `H_MAX`. Addresses 0 and `N-1` are then overwritten with `H_MIN` and `H_MAX`.

`N=6` also writes address 6. That write must be ignored, and reads of addresses 6 and 7 must be 0.

The dump is `build/coefficient_bank_cfg.vcd` and is overwritten by the last configuration.
