# Engineering Log

Very loosely formatted and raw notes in reverse chronological order.

## 11/21/26

I want to understand in depth what this stanza from https://tinytapeout.com/hdl/fpga_vs_asic means:

```
In an FPGA, registers are ‘free’ in that every LUT has a flop. So people are used to doing lots of pipelining and registering. But in an ASIC, these are the most ’expensive’ cells in terms of area, so it’s better to do more with combinational and only use flops where necessary. This might mean doing deeper levels of combinational logic with fewer flops in between.
```

I'm still rusty on digital design, and want to make sure I'm not taking wrong turns early on.

Found out that the docs generation action fails if there's not at least one documented pin in the design, the error wasn't terribly useful: https://github.com/TinyTapeout/tt-support-tools/blob/0922544e6c7f6126047c3fba720b0437fa32a1b8/project_info.py#L27

## 11/22-30/26

Had a few good AI assisted sessions, It's mainly helping me close the unknown unknowns gap. I'm still writing all the RTL myself, but I'm asking for feedback on whether the things I'm writing are idiomatic or have any issues.

So far it helped me uncover some issues (possible output glitching, and an unnecessary requirement to hold input data) on my naive implementation of a uart transmitter, it also helped me make sense of the shift-register-based imlementation from ZipCPU, to the point that I was able to write my (better annotated) own implementation.

I initially thought that SPI was a good idea for the control interface, but I decided against it because it'd take 4 pins instead of 2 if we were to use UART. The CE transition as a frame boundary is not good enough of a reason to lean towards SPI, we can replicate it with magic number boundaries. At the volume of data that we'll be working at, the throughput differences between the 2 are negligible.
