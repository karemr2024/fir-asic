# tb_register8

File: `tb/tb_register8.sv`

Smoke test for [`register8`](../rtl_docs/register8.md). The bench generates a clock and a short stimulus, dumps every signal, and exits. It never reads `q`, so a wrong register still finishes cleanly. A later pass should replace it with a self-checking bench. This documentation pass does not change the bench.

## Run

```sh
make test-register
make wave-register
```

`vvp` is started in `build/`, so the dump is `build/waveform.vcd`. `` `timescale `` is `1ns/1ps`. The clock toggles every 5 ns (10 ns period) and starts at 0.

## Stimulus

`rst` starts at 1, `en` at 0, and `d` at 0. The initial block then waits on absolute delays:

| Time | Action |
| --- | --- |
| 12 ns | `rst = 0` |
| 15 ns | `en = 1`, `d = 42` |
| 25 ns | `en = 0`, `d = 99` |
| 35 ns | `en = 1`, `d = 17` |
| 45 ns | `$finish` |

Several of those assignments land on the same timestep as a rising edge (`clk` rises at 5, 15, 25, 35, and 45 ns). The bench does not establish which value the register samples when stimulus and the clock edge coincide. That is acceptable for a waveform glance and not acceptable as a check of enable timing.

The upgrade should drive `d`, `en`, and `rst` on the inactive edge, or with a nonblocking delay away from the rising edge, and should `$fatal` when `q` does not match the expected hold or capture.
