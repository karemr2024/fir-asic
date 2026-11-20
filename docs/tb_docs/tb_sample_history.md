# tb_sample_history

File: `tb/tb_sample_history.sv`

Self-checking test for [`sample_history`](../rtl_docs/sample_history.md). Shift and reset inputs change on the falling edge. One nanosecond after the next rising edge, `sample_en` is lowered and the bench reads all four taps.

Each tap read sets `tap_idx` and waits 1 ns. The four reads do not wait for another clock. That fails if `sample_out` is registered. The compare uses `!==`, so X or Z fails the case.

## Run

```sh
make test-sample-history
make wave-sample-history
```

The dump is `build/sample_history.vcd`. `` `timescale `` is `1ns/1ps`.

## Sequence

Tap order in the table is newest first: tap 0, tap 1, tap 2, tap 3.

| Step | What is applied | History after the clock |
| --- | --- | --- |
| Reset | `rst` 1, `sample_en` 1, `sample_in` -5 | 0, 0, 0, 0 |
| Shift | 10 | 10, 0, 0, 0 |
| Shift | -20 | -20, 10, 0, 0 |
| Shift | 30 | 30, -20, 10, 0 |
| Shift | -40 | -40, 30, -20, 10 |
| Hold | `sample_en` 0, `sample_in` 127 | -40, 30, -20, 10 |
| Shift | -128 | -128, -40, 30, -20 |
| Reset | `rst` 1, `sample_en` 1, `sample_in` 7 | 0, 0, 0, 0 |

The hold step is the one that must ignore 127. The following shift checks that 10 has fallen out of a full buffer. -128 is the most negative signed 8-bit value. Other depths and the non-power-of-two address guard are in [tb_sample_history_cfg](tb_sample_history_cfg.md).
