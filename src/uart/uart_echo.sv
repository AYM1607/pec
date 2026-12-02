`default_nettype none

module uart_echo (
    input   logic clk,
    input   logic rst_n,
    input   logic rx,
    output  logic tx
);
    // Used to absorb line rate.
    // Our tx and rx are off by 1 in terms of the cycles they take to process
    // one frame.
    logic [7:0] buff;
    logic       pending;

    // Receiver block.
    logic [7:0] data_in;
    logic       rx_valid;
    logic       frame_error;
    uart_rx rx1(clk, rst_n, rx, data_in, rx_valid, frame_error);

    // Transmitter block.
    logic wr, tx_busy;
    logic [7:0] data_out;
    assign wr = rx_valid || pending;
    assign data_out = pending ? buff : data_in;
    uart_tx tx1(clk, rst_n, data_out, wr, tx_busy, tx);

    // Park pending data when tx is busy.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            pending <= 1'b0;
        else if (rx_valid && tx_busy)
            pending <= 1'b1;
        else if (!tx_busy)
            pending <= 1'b0;
    // Buff can be loaded reagardless of busy
    // state, does not matter, it just won't be
    // used.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            buff <= { 8{1'b0} };
        else if (rx_valid)
            buff <= data_in;

    logic _unused = &{frame_error, 1'b0};
endmodule
