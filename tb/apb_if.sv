//============================================================
// File Name   : apb_if.sv
// Description : Reusable APB interface for Data System V3
//
// V3 Enhancements:
// - Supports two independent physical APB interfaces:
//     dut_apb_if -> DUT architectural registers
//     tb_apb_if  -> TB simulation-only Trickbox registers
// - Carries DC, DP and Calculator interrupt signals
// - Provides driver and monitor clocking blocks
// - Supports ACTIVE/PASSIVE APB agents
//
// Purpose:
// - Bundles APB protocol signals and reset
// - Driver drives transactions through drv_cb
// - Monitor captures transactions through mon_cb
// - Same interface definition reused by both APB agents
//
// Clocking:
// - Driver  : input #1step, output #0
// - Monitor : input #1step
//============================================================

interface apb_if (input logic pclk);

    //--------------------------------------------------------
    // Reset
    //--------------------------------------------------------
    logic preset_n;

    //--------------------------------------------------------
    // APB Signals
    //--------------------------------------------------------
    logic        psel;
    logic        penable;
    logic        pwrite;
    logic [15:0] paddr;
    logic [31:0] pwdata;

    logic [31:0] prdata;
    logic        pready;
    logic        pslverr;

    //--------------------------------------------------------
    // Interrupt Signals
    //--------------------------------------------------------
    logic dc_irq;
    logic dp_irq;
    logic calc_irq;

    //========================================================
    // Driver Clocking Block
    //========================================================
    clocking drv_cb @(posedge pclk);

        default input #1step output #0;

        // APB signals driven by driver
        output psel;
        output penable;
        output pwrite;
        output paddr;
        output pwdata;

        // APB slave response
        input prdata;
        input pready;
        input pslverr;

        // Reset and interrupt observation
        input preset_n;
        input dc_irq;
        input dp_irq;
        input calc_irq;

    endclocking

    //========================================================
    // Monitor Clocking Block
    //========================================================
    clocking mon_cb @(posedge pclk);

        default input #1step;

        input preset_n;

        // APB request
        input psel;
        input penable;
        input pwrite;
        input paddr;
        input pwdata;

        // APB response
        input prdata;
        input pready;
        input pslverr;

        // Interrupt observation
        input dc_irq;
        input dp_irq;
        input calc_irq;

    endclocking

    //========================================================
    // Modports
    //========================================================
    modport DRIVER (
        clocking drv_cb
    );

    modport MONITOR (
        clocking mon_cb
    );

endinterface
