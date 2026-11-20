# tb_accumulator

File: `tb/tb_accumulator.sv`

Smoke test for [`accumulator`](../rtl_docs/accumulator.md). The bench resets the accumulator, adds two values, holds, adds a negative value, and clears. It dumps a waveform and does not compare `acc` to anything. A wrong sum still reaches `$finish`. This documentation pass does not change the bench.

## Run

```sh
make test-accumulator
make wave-accumulator
```

The dump is `build/accumulator.vcd`. `` `timescale `` is `1ns/1ps`. The clock toggles every 5 ns and starts at 0, so rising edges are at 5, 15, 25 ns, and so on.

## Stimulus

Inputs change on the falling edge, which avoids the same-edge race in `tb_register8`.

`rst` starts at 1. After the first falling edge the bench clears `rst` and then applies:

| Step | `en` | `d` | `clear` | Intent of the stimulus |
| --- | --- | --- | --- | --- |
| 1 | 1 | 5 | 0 | Add 5 |
| 2 | 1 | 3 | 0 | Add 3 |
| 3 | 0 | 7 | 0 | Hold while `d` changes |
| 4 | 1 | -2 | 0 | Add -2 |
| 5 | 0 | -2 | 1 | Clear, with `en` low |
| 6 | 0 | -2 | 0 | Drop `clear`, then `$finish` |

The comments in the bench name those steps. They are not assertions.

For the RTL as written, the sums on the rising edges after each step are 5, then 8, then 8 (held), then 6, then 0. Those numbers are the behavior of `rtl/accumulator.sv` under this stimulus. The bench does not check them. Wrapping, reset priority against `clear`, and `clear` asserted together with `en` are not stimulated.

The upgrade should compute the expected sum in the testbench and `$fatal` on a mismatch, including a hold cycle and a clear cycle.
