# tb_fir_controller

File: `tb/tb_fir_controller.sv`

Self-checking test for [`fir_controller`](../rtl_docs/fir_controller.md). The bench drives `rst` and `start` on the falling edge and compares every output 1 ns after the rising edge. It does not instantiate `fir_datapath`. The expected sequence is the one that datapath would sample on the following edge.

## Run

```sh
make test-fir-controller
make wave-fir-controller
```

The dump is `build/fir_controller.vcd`. `` `timescale `` is `1ns/1ps`.

## Sequence

| Step | Stimulus | What must happen |
| --- | --- | --- |
| Reset | `rst` 1 and `start` 1 | IDLE. `busy`, `done`, `mac_clear`, and `mac_en` are 0. `tap_idx` is 0. |
| Idle | `rst` 0 and `start` 0 for two clocks | Stay idle |
| One convolution | `start` high for the accepting edge only | CLEAR, then taps 0, 1, 2, 3 with `mac_en` 1 and `done` 0, then one cycle of `done` 1 with `mac_en` 0 and `busy` 1, then idle |
| Start while busy | `start` high again during tap 1 | The next cycle is tap 2, not CLEAR |
| Held start | `start` stays 1 through DONE | After the done cycle there is one idle cycle, and the edge that ends that idle cycle enters CLEAR |
| Second convolution | `start` dropped during the new CLEAR | One more tap sequence and one more done pulse, then the controller stays idle |
| Reset during MAC | `rst` 1 and `start` 1 at tap 1 | Next cycle is idle. Releasing reset with `start` 0 leaves it idle |

`done` is checked low on the tap-3 cycle and high on exactly the following cycle. The held-start case is the defined busy behavior: `start` is not accepted in CLEAR, MAC, or DONE. Other depths, including `N=6` stopping at tap 5, are in [tb_fir_controller_cfg](tb_fir_controller_cfg.md).
