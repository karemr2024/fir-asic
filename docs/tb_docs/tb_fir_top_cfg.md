# tb_fir_top_cfg

File: `tb/tb_fir_top_cfg.sv`

Parameterized self-check for [`fir_top`](../rtl_docs/fir_top.md). The Makefile writes a wrapper under `build/` for each configuration. This Icarus build has no `-P` override.

## Configurations

| Target | `N` | `W_S` | `W_H` | `ACC_W` |
| --- | --- | --- | --- | --- |
| `test-fir-top-n4w8` | 4 | 8 | 8 | 18 |
| `test-fir-top-n8w8` | 8 | 8 | 8 | 19 |
| `test-fir-top-n16w16` | 16 | 16 | 16 | 36 |
| `test-fir-top-n64w16` | 64 | 16 | 16 | 38 |
| `test-fir-top-n6w8` | 6 | 8 | 8 | 19 |
| `test-fir-top-n64w16-acc40` | 64 | 16 | 16 | 40 |

`make test-fir-top-cfg` runs all six. `make test-regression` runs these plus every other bench in the tree.

The bench keeps the coefficients and the time-ordered samples in software arrays. Even addresses are positive and odd addresses are negative. A second convolution flips those signs, writes the most negative coefficient at address 0, and shifts in the most negative sample.

`start` is a one-cycle pulse. The bench checks CLEAR, then taps 0 through `N-1`, then the one-cycle `done`, then IDLE. While tap 0 is visible, `acc` must be 0, including when the previous convolution left a nonzero sum. The running sum is compared after each later tap, and the final value is compared again with `sum_j s[N-1-j] * h[j]`. Exactly `N` cycles of `mac_en` are required. A tap at or above `N` fails the test. For `N=6` that is the check that the controller stops at tap 5.

`ACC_W=40` is the slide width. It is wider than the formula and must produce the same integer sum as `ACC_W=38` on this stimulus.

The dump is `build/fir_top_cfg.vcd` and is overwritten by the last configuration.
