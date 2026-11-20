# tb_fir_controller_cfg

File: `tb/tb_fir_controller_cfg.sv`

Parameterized self-check for [`fir_controller`](../rtl_docs/fir_controller.md). The Makefile writes a wrapper under `build/` for each depth.

## Configurations

| Target | `N` | Last tap | `ADDR_W` |
| --- | --- | --- | --- |
| `test-fir-controller-n4` | 4 | 3 | 2 |
| `test-fir-controller-n8` | 8 | 7 | 3 |
| `test-fir-controller-n16` | 16 | 15 | 4 |
| `test-fir-controller-n64` | 64 | 63 | 6 |
| `test-fir-controller-n6` | 6 | 5 | 3 |

`make test-fir-controller-cfg` runs all five.

Each depth checks reset-while-start, idle with `start` low, a start pulse during tap 1 that must not restart, a held `start` that waits one idle cycle, a second convolution, and reset during MAC. A convolution must present taps 0 through `N-1` and then one `done` cycle, with exactly `N` cycles of `mac_en`. Any `tap_idx >= N` is a failure. For `N=6` that rejects a controller that runs until the 3-bit address is all ones.

The dump is `build/fir_controller_cfg.vcd` and is overwritten by the last configuration.
