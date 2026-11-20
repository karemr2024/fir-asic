# FIR Convolution Accelerator ASIC

8-bit prototype of a time-multiplexed FIR convolution accelerator for EECE 7353 VLSI Design, Fall 2026. The prototype exists to get a working datapath through simulation before widening it. The proposed chip is a 64-tap, 16-bit design aimed at Tiny Tapeout on SkyWater SKY130, once the PDK and shuttle limits are confirmed.

The proposal slides are in [docs/Finite Impulse Response Convolution.pdf](docs/Finite%20Impulse%20Response%20Convolution.pdf).

## Current prototype

The tree holds nine blocks. They use signed integer arithmetic where the operation is arithmetic. `register8` and the standalone `accumulator` stay fixed width. The FIR path is parameterized at elaboration. Defaults are `N=4`, `W_S=8`, and `W_H=8`.

| Block | File | What it does now | Check |
| --- | --- | --- | --- |
| `register8` | `rtl/register8.sv` | 8-bit register, synchronous reset, clock enable | Smoke test. Waveform only. |
| `accumulator` | `rtl/accumulator.sv` | Signed 8-bit input added into a signed 16-bit accumulator | Smoke test. Waveform only. |
| `multiplier` | `rtl/multiplier.sv` | Signed multiply. Defaults `W_S=8`, `W_H=8`, product `W_S+W_H` | Self-checking. `make test-multiplier`, `make test-multiplier-cfg`. |
| `mac` | `rtl/mac.sv` | Signed product into `ACC_W = W_S+W_H+$clog2(N)` (18 at the defaults). `ACC_W` can be overridden | Self-checking. `make test-mac`, `make test-mac-cfg`. |
| `sample_history` | `rtl/sample_history.sv` | `N` signed taps of width `W_S`. Defaults 4 and 8. Tap 0 is newest. Address width is `max(1, clog2(N))` | Self-checking. `make test-sample-history`, `make test-sample-history-cfg`. |
| `coefficient_bank` | `rtl/coefficient_bank.sv` | `N` signed coefficients of width `W_H`. Defaults 4 and 8. Write address and read index are separate | Self-checking. `make test-coefficient-bank`, `make test-coefficient-bank-cfg`. |
| `fir_datapath` | `rtl/fir_datapath.sv` | Memories and MAC. Parameters `N`, `W_S`, `W_H`, `ACC_W`. No FSM | Self-checking. `make test-fir-datapath`, `make test-fir-datapath-cfg`. |
| `fir_controller` | `rtl/fir_controller.sv` | IDLE, CLEAR, taps 0 through `N-1`, one-cycle done. Default `N=4` | Self-checking. `make test-fir-controller`, `make test-fir-controller-cfg`. |
| `fir_top` | `rtl/fir_top.sv` | Controller drives the datapath. Parameters `N`, `W_S`, `W_H`, `ACC_W`. Loads stay outside | Self-checking. `make test-fir-top`, `make test-fir-top-cfg`. |

Module notes: [docs/rtl_docs/](docs/rtl_docs/). Testbench notes: [docs/tb_docs/](docs/tb_docs/).

Not in the tree yet: output scaling and a loader for streaming samples. `fir_top` connects the controller to the datapath. The testbench still writes coefficients and shifts samples, then pulses `start`. The controller accepts `start` only in IDLE and emits one clear cycle, taps 0 through `N-1`, and a one-cycle `done`. The standalone `accumulator` is not the MAC sum. `mac` keeps its own sum because a 16-bit accumulator cannot hold two full-scale 8 x 8 products.

## Proposed specification

These numbers are a configuration of `fir_top`, not a separate datapath. `N=64`, `W_S=16`, `W_H=16` elaborates the connected accelerator. The formula accumulator for that configuration is 38 bits. The 40-bit width below is an `ACC_W` override and is simulated. Scaling, rounding, saturation, streaming, and Q1.15 are still absent.

| Parameter | Proposed target |
| --- | --- |
| Architecture | One time-multiplexed MAC |
| Taps | 64, parameterized |
| Samples and coefficients | 16-bit signed |
| Multiplier | 16 x 16, full 32-bit product |
| Accumulator | 40-bit signed |
| Output | 16-bit after scaling, rounding or truncation, and saturation |
| Sample history | Last 64 samples, described in the slides as a shift register |
| Coefficient storage | 64 x 16-bit, loaded from outside the chip |
| Reference sample rate | 48 kHz |
| Preliminary clock | 50 MHz, to be closed after synthesis |
| Verification | Self-checking RTL compared bit-exact with a fixed-point software model |
| Physical design | Cadence synthesis, timing, place-and-route, and physical verification |

At 48 kHz and 50 MHz there are about 1042 clock cycles per audio sample. A 64-tap MAC uses a small fraction of that. A 64-tap impulse response is about 1.33 ms, which is a short effect, not a full reverb. ADC, DAC, and coefficient-file handling stay off chip.

The 16-bit datapath may use Q1.15. That format is not chosen. Output scaling, rounding, saturation, and coefficient normalization stay open. Every parameterized configuration stays in signed integers and does not encode a fractional format.

## Parameters

Parameters are fixed when the instance is elaborated. A synthesis run sets them on `fir_top`. There is no synthesis script in this tree yet.

| Name | Default | Where it is used |
| --- | --- | --- |
| `N` | 4 | Tap count in the memories, controller, MAC width, datapath, and top |
| `W_S` | 8 | Sample width |
| `W_H` | 8 | Coefficient width |
| `ACC_W` | `W_S + W_H + $clog2(N)` | Accumulator. Optional override, never narrower than the formula in simulation |

Derived widths, not separate overrides:

- Product width is `W_S + W_H`.
- Tap-address width is `(N <= 1) ? 1 : $clog2(N)`, which is `max(1, clog2(N))`.
- The controller's last tap is `N-1`, not the all-ones address.
- A memory read at an index `>= N` returns 0. A coefficient write to such an index is ignored.

`N` must be at least 1. `N=6` is in the regression so a non-power-of-two depth is not only a power-of-two special case. The four required configurations are `(N=4, W=8)`, `(N=8, W=8)`, `(N=16, W=16)`, and `(N=64, W=16)`, with `W_S = W_H = W`.

```systemverilog
fir_top #(.N(64), .W_S(16), .W_H(16), .ACC_W(40)) u_fir (/* ports */);
```

This Icarus build does not take a `-P` parameter flag. `make test-fir-top-n64w16` and the other config targets write a one-line wrapper under `build/` and compile that. `make test-regression` runs every original bench and every config.

## Repository layout

```
rtl/                 synthesizable blocks
tb/                  testbenches, one per block
docs/rtl_docs/       behavior of the current RTL
docs/tb_docs/        what each testbench stimulates and checks
build/               simulator binaries and VCDs (gitignored)
Makefile
```

## Simulation

Requires Icarus Verilog (`iverilog`, `vvp`). Waveform targets expect [Surfer](https://surfer-project.org/).

```sh
make test-register
make wave-register

make test-accumulator
make wave-accumulator

make test-multiplier
make wave-multiplier

make test-mac
make test-mac-cfg
make wave-mac

make test-sample-history
make test-sample-history-cfg
make wave-sample-history

make test-coefficient-bank
make test-coefficient-bank-cfg
make wave-coefficient-bank

make test-fir-datapath
make test-fir-datapath-cfg
make wave-fir-datapath

make test-fir-controller
make test-fir-controller-cfg
make wave-fir-controller

make test-fir-top
make test-fir-top-cfg
make wave-fir-top

make test-regression
make clean
```

`make wave` is an alias for `make wave-register`. `make help` prints the targets above.

`make test-multiplier` prints `ALL MULTIPLIER TESTS PASSED`. Icarus also warns that `multiplier` has no explicit time unit. The testbench supplies `` `timescale 1ns/1ps ``. The warning is recorded in the multiplier note and is not treated as a functional failure.

VCD names, written under `build/` because `vvp` is started there:

| Test | Dump |
| --- | --- |
| `tb_register8` | `build/waveform.vcd` |
| `tb_accumulator` | `build/accumulator.vcd` |
| `tb_multiplier` | `build/multiplier.vcd` |
| `tb_mac` | `build/mac.vcd` |
| `tb_sample_history` | `build/sample_history.vcd` |
| `tb_coefficient_bank` | `build/coefficient_bank.vcd` |
| `tb_fir_datapath` | `build/fir_datapath.vcd` |
| `tb_fir_controller` | `build/fir_controller.vcd` |
| `tb_fir_top` | `build/fir_top.vcd` |

## Git workflow

One functional block per commit, after its simulation passes. The commit contains that block's RTL, testbench, Makefile changes, and the docs that describe it. Documentation that covers the whole tree, including this setup, is its own commit. Unrelated files stay out of the commit.

## Course backend

EECE 7353 provides Cadence for synthesis, timing analysis, place-and-route, and physical verification. The intended process is SkyWater SKY130 (130 nm) through Tiny Tapeout. PDK availability in the course environment is still to be confirmed. The final design has to fit the area and I/O limits of the Tiny Tapeout shuttle that is actually used. Those limits are not recorded here until that shuttle is chosen. No synthesis or place-and-route flow is set up in this repository yet.
