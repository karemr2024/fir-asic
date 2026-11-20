# register8

File: `rtl/register8.sv`

8-bit prototype register. It is the enabled storage element used to learn the simulate-then-commit loop. It is not a sample-history buffer and it is not signed. The proposed FIR stores 16-bit signed samples.

## Ports

| Port | Direction | Width | Meaning |
| --- | --- | --- | --- |
| `clk` | input | 1 | Rising-edge clock |
| `rst` | input | 1 | Synchronous reset |
| `en` | input | 1 | Clock enable |
| `d` | input | 8 | Data in, unsigned |
| `q` | output | 8 | Data out, unsigned |

## Behavior

On each rising edge of `clk`:

1. If `rst` is 1, `q` becomes `8'd0`.
2. Otherwise, if `en` is 1, `q` captures `d`.
3. Otherwise `q` holds.

Reset wins over enable. Both are synchronous. There is no asynchronous reset and no parameterized width.

## Out of scope for this module

- Signed data
- A shift register of the last N samples
- The 16-bit sample width in the proposal

## Verification

[tb_register8](../tb_docs/tb_register8.md) is a smoke test. It dumps a waveform and does not check `q`.

```sh
make test-register
make wave-register
```
