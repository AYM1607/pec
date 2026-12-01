# TODOs!

Notes:
  The chip will have 2 PIO state machines, each with its own independent 32 word program
  memory (RP2040 has one 32 word bank for all SMs). Host control interface is UART.

[ ] UART RX/TX block that can program the two 32 word program memory banks and control registers.
  [ ] Define the memory map: control registers, per SM pages, program RAM windows, FIFO windows, debug page.
  [ ] Frame protocol on the byte stream: fixed size frames, sync bytes, checksum, reply per frame.
  [ ] CTRL semantics: enable/halt/step/restart. Program RAM writable only while halted, clkdiv changes land on tick boundaries.
  [x] uart_rx: oversampled start detect + mid cell sampling; BAUD_DIV shared with uart_tx.
  [x] uart_tx: implemented with a shift register and integer divided CE.
  [ ] uart_echo: First demo on the tt_um module! (use a register to absorb an off by 1 in cycle count between rx and tx blocks)
  [x] Confirm the TT carrier UART pins.
[ ] Core with pull, set, out and jump to implement UART TX.
  [ ] Integer Clock divider.
  [ ] Input FIFO plus OSR.
  [ ] X and Y scratch registers.
  [ ] Formal verification of invariants.
  [ ] Some cocotb tests.
  [ ] Delay/sideset field [12:8] on every instruction with all 5 bits treated as delay for now.
  [ ] PULL blocks on empty FIFO.
  [ ] Pin mapping registers (out and set, base plus count) sized to the TT pin budget.
  [ ] OSR shift direction: hardwired vs RP2040 style config bits.
  [ ] Pin conflict rule when both SMs drive the same pin.
  [ ] Debug state evaluation: live read page (PC/X/Y/OSR/delay/FIFO levels) with halt and step vs no exposed state.
[ ] Verification machinery.
  [ ] Mini PIO assembler in Python, encodings cross-checked against SDK pio_instructions.h.
  [ ] Host side UART BFM plus a golden model of the SM for conformance tests.
  [ ] pec.py host tool (poke/peek/regs/step) working against sim, bench and silicon.
[ ] Bring-up milestones.
  [ ] PIO programmed UART TX at 115200.
  [ ] Move the reset synchronizer from the wrapper into the core.
  [ ] Host loader program on the PC.
  [ ] GATES=yes netlist sims.
[x] Hardcoded UART on the FPGA that successfully communicates with a usb adapter.
[x] Set up self-hosted runners on one of my linux towers to bring down hardening time.
[x] Ensure all workflows work on the self-hosted runner.
