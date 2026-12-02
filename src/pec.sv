/*
 * Copyright (c) 2026 Mariano Uvalle
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_aym1607_pec (
    input  logic [7:0] ui_in,    // Dedicated inputs
    output logic [7:0] uo_out,   // Dedicated outputs
    input  logic [7:0] uio_in,   // IOs: Input path
    output logic [7:0] uio_out,  // IOs: Output path
    output logic [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  logic       ena,      // always 1 when the design is powered, so you can ignore it
    input  logic       clk,      // clock
    input  logic       rst_n     // reset_n - low to reset
);
  // Synchronize the reset.
  logic [2:0] rst_sync_vec_n;
  always_ff @(posedge clk or negedge rst_n)
      if (!rst_n)  rst_sync_vec_n <= 3'b000; // Asserted immediately.
      else            rst_sync_vec_n <= {rst_sync_vec_n[1:0], 1'b1}; // Released synchronously.
  logic sync_rst_n;
  assign sync_rst_n = rst_sync_vec_n[2];

  // All output pins must be assigned. If not used, assign to 0.
  assign uio_out = 0;
  assign uio_oe  = 0;

  logic uart_ctrl_tx, uart_ctrl_rx;
  uart_echo echo(
    clk,
    sync_rst_n,
    uart_ctrl_rx,
    uart_ctrl_tx
  );
  assign uart_ctrl_rx = ui_in[7];
  assign uo_out = { uart_ctrl_tx, {7{1'b0}} };

  // List all unused inputs to prevent warnings
  logic _unused = &{uio_in, ena, 1'b0};

endmodule
