# tb_coefficient_bank

File: `tb/tb_coefficient_bank.sv`

Self-checking test for [`coefficient_bank`](../rtl_docs/coefficient_bank.md). Write and reset inputs change on the falling edge. Before the capturing rising edge, the bench reads `tap_idx == coeff_addr` and requires the old value. One nanosecond after that rising edge, `coeff_we` is lowered and the new value must be present. The bench then reads all four addresses.

Each read sets `tap_idx` and waits 1 ns. The four reads do not wait for another clock. That fails if `coeff_out` is registered. The compare uses `!==`, so X or Z fails the case.

## Run

```sh
make test-coefficient-bank
make wave-coefficient-bank
```

The dump is `build/coefficient_bank.vcd`. `` `timescale `` is `1ns/1ps`.

## Sequence

Bank order in the table is coefficient 0, 1, 2, 3.

| Step | What is applied | Bank after the clock |
| --- | --- | --- |
| Reset | `rst` 1, `coeff_we` 1, address 2, data -5 | 0, 0, 0, 0 |
| Write | address 0 = 10 | 10, 0, 0, 0 |
| Write | address 1 = -20 | 10, -20, 0, 0 |
| Write | address 2 = 30 | 10, -20, 30, 0 |
| Write | address 3 = -40 | 10, -20, 30, -40 |
| Hold | `coeff_we` 0, address 0, data 127 | 10, -20, 30, -40 |
| Overwrite | address 1 = 127 | 10, 127, 30, -40 |
| Overwrite | address 0 = -128 | -128, 127, 30, -40 |
| Overwrite | address 3 = -128 | -128, 127, 30, -128 |
| Reset | `rst` 1, `coeff_we` 1, address 1, data 7 | 0, 0, 0, 0 |

The hold step is the one that must ignore 127. The overwrites check that only the addressed entry changes. -128 and 127 are the signed 8-bit extremes. Other depths and the non-power-of-two address guard are in [tb_coefficient_bank_cfg](tb_coefficient_bank_cfg.md).
