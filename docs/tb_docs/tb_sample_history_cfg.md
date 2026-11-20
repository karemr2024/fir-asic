# tb_sample_history_cfg

File: `tb/tb_sample_history_cfg.sv`

Parameterized self-check for [`sample_history`](../rtl_docs/sample_history.md). The Makefile writes a wrapper under `build/` for each configuration.

## Configurations

| Target | `N` | `W_S` | `ADDR_W` |
| --- | --- | --- | --- |
| `test-sample-history-n4w8` | 4 | 8 | 2 |
| `test-sample-history-n8w8` | 8 | 8 | 3 |
| `test-sample-history-n16w16` | 16 | 16 | 4 |
| `test-sample-history-n64w16` | 64 | 16 | 6 |
| `test-sample-history-n6w8` | 6 | 8 | 3 |

`make test-sample-history-cfg` runs all five.

The expected history is a software array. Each shift moves that array, then the bench reads every legal tap 1 ns apart with no extra clock. It also checks hold, a shift of `S_MIN` and `S_MAX`, and a reset that discards a requested shift.

`N=6` uses a 3-bit address. Indices 6 and 7 must read 0. A power-of-two depth has no spare address, so that check is skipped there.

The dump is `build/sample_history_cfg.vcd` and is overwritten by the last configuration.
