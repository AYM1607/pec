# AGENTS.md

Notes for AI agents working on PEC.

## What this repo is

PEC is a protocol emulator chip, binary compatible with RP2040 PIO v0.
It is an entry for the Jane Street protocol-emulator contest (deadline Jan 18, 2027),
taped out through TinyTapeout on IHP CMOS5L 130nm.

- Silicon: 8x4 tiles, 50 MHz, top module `tt_um_aym1607_pec`.
- Prototyping board: ULX3S (LFE5U-85F, CABGA381). 25 MHz osc, PLL to 50 MHz.

## Hard rules

- The human writes all HDL. Do not write or rewrite RTL for them.
- The human writes all project docs. Do not edit README.md or docs/. Suggest doc/log entries in chat instead.
- Allowed work: debugging, review, teaching, running tools, tests, scripts (Python, Makefile, .ys), CI and tooling chores.
- Throwaway or reference code goes in /tmp/. Never in this repo.
- The contest allows AI use, but the writeup must describe it. Keep claims accurate ant traceable.
- Verify claims with tools, not memory. Run verilator/yosys/cocotb before you state a result.

## Commands

mise puts oss-cad-suite/bin on PATH. Run everything from repo root.

- `mise run fpga-synth` — yosys, nextpnr, ecppack. Output in build/.
- `mise run fpga-flash` — openFPGALoader to the ULX3S.
- `make -C test` — cocotb on icarus. Add `GATES=yes` for CMOS5L netlist sims.
- SystemVerilog needs `read_verilog -sv` in .ys files.

## Conventions

- Pass one-cycle output pulses through a flop. `assign valid = (state == X && ctr == 0)` glitches when both registers flip on the same edge, a flop hides it at the cost of, well... One flop.
- Tests target the TT boundary (test/tb.sv wraps the tt_um ports). Wrapper code gets separate tests, and never hardens.
- Keep `PROJECT_SOURCES` in test/Makefile in sync with `source_files` in info.yaml. Only src/ files harden.
- Reset style: assert async, release through a 2-3 flop synchronizer inside the core. Raw rst_n feeds only that synchronizer.
- No logic in clock paths. Use clock enables (`if (ce)`) instead.
- The FPGA wrapper stays dumb: PLL, pin and IOBUF mapping, one AND of async reset sources. Nothing else.
- RTL style: `default_nettype none`, explicit widths and casts, `default:` arms in always_comb, `assign` (not declaration initializers), packed port vectors.
- Lint gates before hardware: `verilator --lint-only -Wall` and yosys must both be silent.
- EHXPLLL on ECP5 needs the analog loop attributes plus external CLKFB feedback, or it never locks on real hardware.
- icarus is 4-state. It is the truth for X and reset coverage in the GATES flow. Verilator is 2-state. Do not use it there.
- nextpnr flags: `--85k --package CABGA381`, LPF is fpga/ulx3s_v318.lpf.
- cocotb tests are Python. Local engine is the bundled 2.1.0.dev0, requirements.txt pins 2.1.0. Keep one engine across local and CI.
