# FIR Convolution Accelerator ASIC

8-bit prototype of a time-multiplexed FIR convolution accelerator for EECE 7353 VLSI Design, Fall 2026. The prototype exists to get a working datapath through simulation before widening it. The proposed chip is a 64-tap, 16-bit design aimed at Tiny Tapeout on SkyWater SKY130, once the PDK and shuttle limits are confirmed.

The proposal slides are in [docs/Finite Impulse Response Convolution.pdf](docs/Finite%20Impulse%20Response%20Convolution.pdf).

## Current prototype

The tree holds nine blocks. They use signed integer arithmetic where the operation is arithmetic. `multiplier`, `mac`, `sample_history`, `coefficient_bank`, `fir_controller`, and `fir_datapath` take elaboration-time parameters. `fir_top` is still the fixed 4-tap prototype and still pads the 18-bit accumulator onto a 32-bit port.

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
| `fir_top` | `rtl/fir_top.sv` | Controller drives the 4-tap datapath. Loads stay outside | Self-checking. `make test-fir-top`. |

Module notes: [docs/rtl_docs/](docs/rtl_docs/). Testbench notes: [docs/tb_docs/](docs/tb_docs/).

Not in the tree yet: output scaling and a loader for streaming samples. `fir_top` connects the controller to the datapath. The testbench still writes coefficients and shifts samples, then pulses `start`. The controller accepts `start` only in IDLE and emits one clear cycle, taps 0 through `N-1`, and a one-cycle `done`. The datapath passes those parameters through. `fir_top` still instantiates the defaults, so the connected accelerator is 4 taps of 8 bits. The standalone `accumulator` is not the MAC sum. `mac` keeps its own sum because a 16-bit accumulator cannot hold two full-scale 8 x 8 products. The default width is the formula above, which is 18 bits for the current 4-tap prototype. 32 bits and the proposed 40 bits are wider overrides, not the default.

## Proposed specification

These numbers are the target configuration. The multiplier, MAC, memories, controller, and datapath already take the widths and the tap count. The connected top does not yet.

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

The 16-bit datapath may use Q1.15. That format is not chosen. Output scaling, rounding, saturation, and coefficient normalization stay open until the full-width datapath is designed. The 8-bit prototype stays in signed integers and does not encode a fractional format.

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
make wave-fir-top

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
