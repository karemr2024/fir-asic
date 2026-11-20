# tb_mac_cfg

File: `tb/tb_mac_cfg.sv`

Parameterized self-check for [`mac`](../rtl_docs/mac.md). The Makefile writes a small wrapper under `build/` for each configuration because this Icarus build has no `-P` parameter override.

## Configurations

| Target | `N` | `W_S` | `W_H` | `ACC_W` |
| --- | --- | --- | --- | --- |
| `test-mac-n4w8` | 4 | 8 | 8 | 18 (default) |
| `test-mac-n8w8` | 8 | 8 | 8 | 19 |
| `test-mac-n16w16` | 16 | 16 | 16 | 36 |
| `test-mac-n64w16` | 64 | 16 | 16 | 38 |
| `test-mac-n4w8-acc32` | 4 | 8 | 8 | 32 (override) |

`make test-mac-cfg` runs all five. The expected product and the running sum are `longint` arithmetic in the testbench. The bench accumulates `N` copies of the full-scale positive product `S_MIN * H_MIN`, then one `S_MIN * H_MAX`, then checks that `clear` returns the sum to 0 while `en` is low. It also checks hold and that `clear` wins over `en` on the small operands 5, -2, -4, -3, 6, and 7.

A manual `ACC_W=17` elaboration, not part of the suite, hits the `$fatal` in `mac` at time 0.

The dump is `build/mac_cfg.vcd` and is overwritten by the last configuration.
