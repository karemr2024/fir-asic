# tb_fir_top

File: `tb/tb_fir_top.sv`

Self-checking integration test for [`fir_top`](../rtl_docs/fir_top.md). The bench loads both memories, pulses `start` for one accepting edge, and checks the controller outputs and `acc` one nanosecond after every following rising edge.

`sample_in` is held at 99 and `coeff_in` at -7 during the run, with both write enables low.

## Run

```sh
make test-fir-top
make wave-fir-top
```

The dump is `build/fir_top.vcd`. `` `timescale `` is `1ns/1ps`.

## First convolution

\(h = [1, 2, 3, 4]\) and \(s = [1, 2, 3, 4]\), samples shifted in that time order. Newest sample first, the pairs are \((4,1), (3,2), (2,3), (1,4)\).

| After the edge that enters | `acc` | `done` |
| --- | --- | --- |
| CLEAR | 0, the reset value, not yet cleared by this run | 0 |
| MAC tap 0 | 0 | 0 |
| MAC tap 1 | 4 | 0 |
| MAC tap 2 | 10 | 0 |
| MAC tap 3 | 16 | 0 |
| DONE | 20 | 1 |
| IDLE | 20 | 0 |

The tap-3 row is the check that `done` is still low before the final add. The DONE row is the check that the result is 20 when `done` is high. `mac_en` is high on exactly the four tap rows.

## Second convolution

The memories are reloaded before the next `start`:

\[
h = [1, -1, 1, -1], \quad s = [4, 3, 2, 1]
\]

Newest sample first, the products are \(1 \times 1\), \(2 \times -1\), \(3 \times 1\), and \(4 \times -1\).

| After the edge that enters | `acc` |
| --- | --- |
| CLEAR | 20, left by the first run |
| MAC tap 0 | 0 |
| MAC tap 1 | 1 |
| MAC tap 2 | -1 |
| MAC tap 3 | 2 |
| DONE | -2 |

The 0 on tap 0 shows the clear removed the previous 20. The final -2 is not \(20 + (-2)\). The two runs are separate sums.

The accumulator wire is the default width, 18 bits. The same numeric expects are used. Other depths, a software reference, and `ACC_W=40` are in [tb_fir_top_cfg](tb_fir_top_cfg.md). The bench does not cover a held `start` or output saturation.
