`default_nettype none

// uart_rx implements a uart receiver with a shift register.
//
// rx is synchronized because it's an async signal, i.e coming from a separate
// clock domain. Data bits are sampled at the "center" instead of the clock
// edges so we can tolerate clock skews. Sampled bits are shifted into `data`,
// and rx_valid is strobed if the frame is valid.
module uart_rx #(
    // Hardcoded for 115200 baud from a 50MHz clock for now.
    parameter int BAUD_DIV = 434
)(
    input   logic clk,
    input   logic rst_n,
    input   logic rx,
    output  logic [7:0] data,
    output  logic rx_valid,
    output  logic frame_error
);
    // Synchronize rx, 4 flops because this signal can be a cable being
    // physically connected, and thus chatty, and we also use this as
    // "previous rx", so expecting the signal to be synchronized by flop 3.
    logic [3:0] rx_sync;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            // Technically the idle condition is 1, _but_ I think this is
            // cleaner in the case when the other side is disconnected,
            // and then connected. We go from a 0 to a 1 so we don't detect
            // a start bit. The alternative is, if the other end is
            // disconnected, we're constantly reading invalid frames.
            // May be a power implication in actual silicon?
            rx_sync <= 4'b0000;
        else
            rx_sync <= { rx_sync[2:0], rx };
    // We use _prev to detect the falling edge.
    logic synced_rx, synced_rx_prev;
    // This one's subtle, in this case, the closer to rx_sync[0]
    // the "newer" the sample. Make sense if you think about the
    // bits "flowing" to the left. Our snapshot in time is flop 3
    // our past snapshot "prev" now being at flop 4.
    assign synced_rx        = rx_sync[2];
    assign synced_rx_prev   = rx_sync[3];

    // UART RX states.
    typedef enum logic [1:0] {
        IDLE,   // Waits until the falling edge of the start bit.
        START,  // Confirms that rx is still low and the falling edge wasn't a glitch.
        DATA,   // Reads 8 bits from rx every BAUD_DIV cycles.
        STOP    // Confirms the validity of the frame by also sampling the stop bit, goes to idle afterwards regardless.
    } statetype;
    statetype state, nextstate;


    // baud counter.
    localparam int CTR_W = $clog2(BAUD_DIV);
    logic [CTR_W-1:0] baud_counter;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            // We're detecting, so this does not need to count unless it was
            // actually loaded by one of the state transitions.
            baud_counter <= {CTR_W{1'b0}};
        else if (nextstate == START)
            // We spend one cycle in 0. For even divisors we sample as follows:
            // | 0 | 1 | 0 | 1 |
            //           ^
            // For odd dividers we sample the actual middle bit:
            // | 0 | 1 | 0 | 1 | 0 |
            //           ^
            baud_counter <= baud_counter == 0 ? CTR_W' ((BAUD_DIV/2) - 1) : baud_counter - 1;
        else if (nextstate == DATA || nextstate == STOP)
            baud_counter <= baud_counter == 0 ? CTR_W' (BAUD_DIV - 1) : baud_counter - 1;
        else if (nextstate == IDLE)
            baud_counter <= {CTR_W{1'b0}};

    // bits left counter.
    logic [2:0] bit_counter;
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            bit_counter <= 3'b000;
        else if (state == START && nextstate == DATA)
            bit_counter <= 3'b111;
        else if (state == DATA && baud_counter == 0)
            bit_counter <= bit_counter - 1;

    // Next state logic:
    always_comb
        case (state)
            // Exit IDLE if we detect a falling edge.
            IDLE:   nextstate = statetype'(!synced_rx && synced_rx_prev ? START : IDLE);
            // Exit START if rx is still 0 after the counter ends.
            START:  nextstate = statetype'(baud_counter    != 0 ? START    :
                                           synced_rx       == 0 ? DATA     : IDLE);
            // Exit DATA when we're out of bits to read.
            DATA:   nextstate = statetype'(bit_counter == 0 && baud_counter == 0 ? STOP : DATA);
            // Always go back to idle after stop, regardless of output.
            STOP:   nextstate = statetype'(baud_counter == 0 ? IDLE : STOP);
            // Should never happen, the above covers all enum values.
            default:
                nextstate = IDLE;
        endcase
    // FSM to transition the states:
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            state <= IDLE;
        else
            state <= nextstate;

    // Shift bits in:
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n)
            data <= 8'd0;
        else if (state == DATA && baud_counter == 0)
            data <= { synced_rx, data[7:1] };
    
    // Don't output comb whose inputs are flop outputs,
    // causes glitches as flops don't transition at the same time.
    // These only strobe for one cycle, but it's enough for consumers to
    // extract the byte out of `data`.
    always_ff @(posedge clk, negedge rst_n)
        if (!rst_n) begin
            rx_valid      <= 1'b0;
            frame_error   <= 1'b0;
        end else begin
            // Frame valid if the stop bit is sampled high, invalid otherwise.
            rx_valid      <= state == STOP && baud_counter == 0 && synced_rx;
            frame_error   <= state == STOP && baud_counter == 0 && !synced_rx;
        end
endmodule
