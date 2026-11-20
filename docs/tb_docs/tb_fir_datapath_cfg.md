# tb_fir_datapath_cfg

File: `tb/tb_fir_datapath_cfg.sv`

Parameterized self-check for [`fir_datapath`](../rtl_docs/fir_datapath.md). The bench is still the controller. The Makefile writes a wrapper under `build/` for each configuration.

## Configurations

| Target | `N` | `W_S` | `W_H` | `ACC_W` |
| --- | --- | --- | --- | --- |
| `test-fir-datapath-n4w8` | 4 | 8 | 8 | 18 |
| `test-fir-datapath-n8w8` | 8 | 8 | 8 | 19 |
| `test-fir-datapath-n16w16` | 16 | 16 | 16 | 36 |
| `test-fir-datapath-n64w16` | 64 | 16 | 16 | 38 |
| `test-fir-datapath-n6w8` | 6 | 8 | 8 | 19 |

`make test-fir-datapath-cfg` runs all five.

Coefficients and samples are stored in software arrays as they are written. Even taps get a positive coefficient and odd taps get its negation. Samples use the opposite sign pattern. After a full load, tap `j` must hold sample `s[N-1-j]` and coefficient `h[j]`.

Each dot product asserts `mac_clear` and `mac_en` together and requires `acc` to become 0. It then accumulates taps 0 through `N-1`. The expected product and running sum are `longint` multiplies of the software arrays. The final `acc` is also compared with a separate loop, `sum_j s[N-1-j] * h[j]`. Storage is read back after the sum, so a MAC must not shift or write.

A second convolution overwrites `h[0]` with the most negative coefficient and shifts in the most negative sample. Clear must drop the previous sum before that convolution.

For `N=6`, tap index 6 must read a zero sample and a zero coefficient.

The dump is `build/fir_datapath_cfg.vcd` and is overwritten by the last configuration.
