`default_nettype none

// uart_tx_fsm implements a uart transmitter
// as an FSM, hardcoded to 8 data bits
// and no parity bit.
module uart_tx_fsm #(
    // We gotta generate a clock-enable that makes the output
    // baud accurate.
    // Timer hardcoded for now assuming clk is 50MHz, and
    // desired output is at 115200 baud.
    parameter int BAUD_DIV = 434
)(
    input   logic clk,
    input   logic rst_n,
    input   logic [7:0] data,
    input   logic wr,   // Triggers a transmission of `data`.
    output  logic busy, // HIGH when not indling.
    output  logic tx
);
    localparam int CTR_W = $clog2(BAUD_DIV);
    logic [CTR_W-1:0] counter; // Size the counter to the parameter.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            counter <= CTR_W' (BAUD_DIV - 1); // Sub 1 because we spend a cycle in 0.
        else if (wr && !busy)
            counter <= CTR_W' (BAUD_DIV - 1);
        else if (counter > 0)
            counter <= counter - 1;
        else
            counter <= CTR_W' (BAUD_DIV - 1);
    logic ce;
    assign ce = counter == 0;

    // 11 states, one for each bit (including start and stop),
    // plus one for idling.
    typedef enum logic [3:0] {
        S0, S1, S2, S3, S4, S5, S6, S7, S8, S9, S10
    } statetype;
    statetype state, nextstate;

    // State register.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)             state <= S0;
        // Idle exit should happen at clk cadence so it aligns with the
        // counter reset.
        else if (state == S0)   state <= nextstate;
        // The rest of the transitions happen ad baud cadence.
        else if (ce)            state <= nextstate;

    // Next state logic:
    // NOTE: This design has a flaw because most state transitions
    // need more than 1 bit flipping, so the output can glitch to the
    // wrong bit from `data`.
    always_comb
        case (state)
            S0: if (wr) nextstate = S1;
                else    nextstate = S0;
            S1:     nextstate = S2;
            S2:     nextstate = S3;
            S3:     nextstate = S4;
            S4:     nextstate = S5;
            S5:     nextstate = S6;
            S6:     nextstate = S7;
            S7:     nextstate = S8;
            S8:     nextstate = S9;
            S9:     nextstate = S10;
            S10:    nextstate = S0;
            default: // Shouldn't happen, here for completeness.
                nextstate = S0;
        endcase

    // Output logic:
    assign busy = state != S0;
    // NOTE: This design has a flaw, the "host" must hold `data`
    // stable during the whole frame, as opposed as it being
    // "loaded" when the transmission is triggered.
    always_comb
        case (state)
            S0:     tx = 1'b1;      // Hold HIGH when idling.
            S1:     tx = 1'b0;      // Start bit.
            S2:     tx = data[0];   // LSB first.
            S3:     tx = data[1];
            S4:     tx = data[2];
            S5:     tx = data[3];
            S6:     tx = data[4];
            S7:     tx = data[5];
            S8:     tx = data[6];
            S9:     tx = data[7];
            S10:    tx = 1'b1;      // Stop bit.
            default: // Shouldn't happen, here for completeness.
                tx = 1'b1;
        endcase
endmodule
