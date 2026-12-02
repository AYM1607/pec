`default_nettype none

module uart_tx_hello (
    input   logic clk,
    input   logic rst_n,
    output  logic tx
);
    // Message ROM with derive byte count.
    localparam logic [8*15-1:0] MSG = "Hello, World!\015\n"; // Icarus doesn't like \r, so using octal for it.
    localparam int NBYTES = $bits(MSG)/8;

    logic busy;
    logic wr;
    logic [7:0] data;

    // Only 2 states, but worth making them readable.
    typedef enum logic { WAIT, SEND } statetype;
    statetype state;

    // Walk the ROM.
    logic [3:0] rom_idx;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n) begin
            state <= WAIT;
            rom_idx <= 0;
        end else if (state == WAIT && !busy) begin
            state <= SEND;
        end else if (state == SEND) begin
            state <= WAIT;
            rom_idx <= 4'((rom_idx + 1) % NBYTES);
        end
    assign wr = state == SEND;
    assign data = MSG[8*(NBYTES - 1 - int'(rom_idx)) +: 8]; // Using indexed part-select to easily walk the ROM "little endian".

    // Instantiate the transmitter proper.
    uart_tx utx1(clk, rst_n, data, wr, busy, tx);
endmodule
