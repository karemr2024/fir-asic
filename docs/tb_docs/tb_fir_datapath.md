# tb_fir_datapath

File: `tb/tb_fir_datapath.sv`

Self-checking integration test for [`fir_datapath`](../rtl_docs/fir_datapath.md). The bench is the controller. Inputs change on the falling edge. Combinational sample, coefficient, and product checks happen 1 ns after that falling edge, before the capturing rising edge. Accumulator checks happen 1 ns after the rising edge. Storage walks set `tap_idx` and wait 1 ns per tap, with the enables already low, so they do not shift or write.

The compare uses `!==`, so X or Z fails the case.

## Run

```sh
make test-fir-datapath
make wave-fir-datapath
```

The dump is `build/fir_datapath.vcd`. `` `timescale `` is `1ns/1ps`.

## Stimulus

Coefficients are written as \(h[j]\) at address \(j\):

\[
h = [1, 2, 3, 4]
\]

Samples then shift in time order \(s[0], s[1], s[2], s[3]\):

\[
s = [1, 2, 3, 4]
\]

After those four shifts, tap 0 is the newest sample. The buffer and the bank, listed tap 0 first, are:

| Tap | Sample \(s[3-j]\) | Coefficient \(h[j]\) | Product |
| --- | --- | --- | --- |
| 0 | 4 | 1 | 4 |
| 1 | 3 | 2 | 6 |
| 2 | 2 | 3 | 6 |
| 3 | 1 | 4 | 4 |

That is one output sample of the convolution

\[
o[3] = \sum_{j=0}^{3} h[j]\, s[3-j] = 4(1)+3(2)+2(3)+1(4) = 20.
\]

## Sequence

| Step | What is checked |
| --- | --- |
| Reset | `sample_en`, `coeff_we`, and `mac_en` are all 1 with nonzero data. `acc` is 0 and both memories are 0. |
| Load \(h\) | Addresses 0..3 receive 1, 2, 3, 4. Samples stay 0. |
| Shift \(s\) | Newest tap after each shift is 1, then 2, then 3, then 4. Final samples are 4, 3, 2, 1. Coefficients are unchanged. |
| Clear | `mac_clear` and `mac_en` are both 1. `acc` stays 0. A distracting `sample_in` of 99 is ignored because `sample_en` is 0. |
| MAC taps 0..3 | Products 4, 6, 6, 4. `acc` steps \(0 \rightarrow 4 \rightarrow 10 \rightarrow 16 \rightarrow 20\). |
| Hold check | The same sample and coefficient vectors are read back after the four accumulates. |
| Clear | `acc` returns from 20 to 0. The memories still hold. |

Each MAC cycle also checks `sample_out` and `coeff_out` for that shared `tap_idx` before the rising edge. `sample_en` and `coeff_we` stay 0, and the write data is a distractor (`sample_in` 99, `coeff_in` -7).

The accumulator wire is the default width, 18 bits. The same numeric expects are used. Other depths, both signs, and a software dot product are in [tb_fir_datapath_cfg](tb_fir_datapath_cfg.md).
