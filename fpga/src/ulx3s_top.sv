`default_nettype none

module ulx3s_top (
    input logic clk_25mhz,
    input logic [6:0]btn,
    output logic ftdi_rxd,
    input logic ftdi_txd
);

    // The PEC ASIC runs at 50MHz, match it with a PLL
    // so we can stay time accurate during fpga prototyping.
    //
    // f_CLKOP = Fin / CLKI_DIV * CLKFB_DIV = 25MHz / 1 * 2 = 50MHz
    // f_VCO = f_CLKOP * CLKOP_DIV = 400MHz (within the 400..800MHz range)
    //
    // Derived from prjtrellis: https://github.com/YosysHQ/prjtrellis/blob/9febd0ee5e86ebe8e7342c98ef68419ebea24e24/examples/ulx3s/pll_120.v#L11-L45
    logic clk_50mhz;
    logic pll_lock;
    (* ICP_CURRENT="12" *)
    (* LPF_RESISTOR="8" *)
    (* MFG_ENABLE_FILTEROPAMP="1" *)
    (* MFG_GMCREF_SEL="2" *)
    EHXPLLL #(
        .CLKI_DIV   (1),
        .CLKFB_DIV  (2),
        .CLKOP_DIV  (8),
        .FEEDBK_PATH("CLKOP"),
        .PLL_LOCK_MODE(0),
        .INT_LOCK_STICKY("DISABLED")
    ) pll_50mhz (
        .CLKI   (clk_25mhz),
        .CLKOP  (clk_50mhz),
        .CLKFB  (clk_50mhz),
        .LOCK   (pll_lock),
        // These are active high, don't let them float.
        .RST    (1'b0),
        .STDBY  (1'b0)
    );

    // These are the signals required by PEC.
    logic [7:0] ui_in;    // Dedicated inputs
    logic [7:0] uo_out;   // Dedicated outputs
    logic [7:0] uio_in;   // IOs: Input path
    logic [7:0] uio_out;  // IOs: Output path
    logic [7:0] uio_oe;   // IOs: Enable path (active high: 0=input, 1=output)
    logic       rst_n;
    tt_um_aym1607_pec pec(
        ui_in,
        uo_out,
        uio_in,
        uio_out,
        uio_oe,
        1'b1,       // This is ena, pretty much ignored by PEC.
        clk_50mhz,  // IMPORTANT: Use the 50MHz clock to stay clock accurate with silicon.
        rst_n
    );

    // Connect upper bits of in and out to the FTDI's tx and rx respectively.
    assign ftdi_rxd = uo_out[7];
    assign ui_in = { ftdi_txd, {7{1'b0}} };
    // Tie the bidirectional input to 0 for now.
    assign uio_in = { 8{1'b0} };

    // Physical button is active high, so both of these signals signify
    // a reset when they're LOW.
    assign rst_n = btn[0] && pll_lock;
endmodule
