`default_nettype none

// uart_tx implements a uart transmitter
// with a shift register.
//
// Loads data and starts transmission on
// a `wr` held high for a cycle when idling,
// done transmitting on a `busy` negative edge.
module uart_tx #(
    // Hardcoded for 115200 baud from a 50MHz clock for now.
    parameter int BAUD_DIV = 434
)(
    input logic clk,
    input logic rst_n,
    input logic [7:0] data,
    // Triggers the transmission of `data`.
    input logic wr,
    // Held HIGH when transmitting.
    output logic busy,
    output logic tx
);
    // Integer clock divisor to match baud rate,
    // the ce signal should only be used as a clock enable.
    localparam int CTR_W = $clog2(BAUD_DIV);
    logic [CTR_W-1:0] baud_counter;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            baud_counter <= CTR_W' (BAUD_DIV-1);    // Sub 1 because we spend a cycle on 0.
        else if (wr && !busy)                       // Reset counter aligned with the accept condition.
            baud_counter <= CTR_W' (BAUD_DIV-1);
        else if (baud_counter > 0)                       // Counting down from BAUD_DIV.
            baud_counter <= baud_counter - 1;
        else
            baud_counter <= CTR_W' (BAUD_DIV-1);    // Counter reached 0.
    logic ce;
    assign ce = baud_counter == 0;

    // Count how many bits we've left to transmit.
    logic [3:0] bit_counter;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            bit_counter <= 4'b0;
        else if (wr && !busy)
            bit_counter <= 4'd10;
        else if (ce && bit_counter != 0) // Gate clock enable, and avoid underflow.
            bit_counter <= bit_counter - 1;
    assign busy = bit_counter > 0;

    // Shift register.
    logic [9:0] shft_reg; // 8 bits for data, one for start, and one for stop.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            shft_reg <= {10{1'b1}}; // Must reset to 1s because that's the UART idle condition.
        // Load the new frame when "accepting" another write request.
        else if (wr && !busy)
            shft_reg <= {1'b1, data, 1'b0}; // UART is LSB first, from right to left: start, data (lsb), stop.
        // Frame bits are shfited out at baud cadence.
        else if (ce)
            shft_reg <= {1'b1, shft_reg[9:1]}; // Shifting right, inserting 1s to degenerate to the idling condition.
    ////////// The output is the right end of the register ////////// 
    assign tx = shft_reg[0];

endmodule
