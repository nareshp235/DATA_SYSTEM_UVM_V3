//============================================================
// File Name   : data_sys_tb_top.sv
// Description : Top-level testbench for Data System V3
//
// Purpose:
// - Instantiates DUT and TB Trickbox
// - Creates two independent physical APB interfaces
// - Generates common clock/reset
// - Publishes virtual interfaces through UVM config_db
// - Starts UVM test using run_test()
// - Enables optional FSDB waveform dumping
//
// V3 Architecture:
//   DUT APB Agent -> DUT APB IF -> data_sys_top
//   TB  APB Agent -> TB  APB IF -> tb_trickbox
//============================================================

module data_sys_tb_top;

    import uvm_pkg::*;
    import data_sys_tb_pkg::*;
    `include "uvm_macros.svh"

    //========================================================
    // Clock
    //========================================================
    logic pclk;

    //========================================================
    // Physical APB Interfaces
    //========================================================
    apb_if dut_apb_if(pclk);
    apb_if tb_apb_if(pclk);

    //========================================================
    // TB Trickbox Control Signals
    //========================================================
    logic       tb_enable;
    logic       error_inject_enable;
    logic       simulation_mode;
    logic       tb_event_trigger;

    logic [4:0] error_type;
    logic [2:0] error_target;
    logic       error_trigger;

    logic [5:0] checker_enable;

    //========================================================
    // TB Status Signals
    //========================================================
    logic        tb_model_active;
    logic        error_armed;
    logic        error_applied;
    logic        error_completed;
    logic [5:0]  checker_status;
    logic [31:0] checker_error_count;

    //========================================================
    // DUT Instantiation
    //========================================================
    data_sys_top dut (

        .pclk           (pclk),
        .preset_n       (dut_apb_if.preset_n),

        // DUT APB
        .psel           (dut_apb_if.psel),
        .penable        (dut_apb_if.penable),
        .pwrite         (dut_apb_if.pwrite),
        .paddr          (dut_apb_if.paddr),
        .pwdata         (dut_apb_if.pwdata),

        .prdata         (dut_apb_if.prdata),
        .pready         (dut_apb_if.pready),
        .pslverr        (dut_apb_if.pslverr),

        // Interrupts
        .dc_irq         (dut_apb_if.dc_irq),
        .dp_irq         (dut_apb_if.dp_irq),
        .calc_irq       (dut_apb_if.calc_irq)
    );

    //========================================================
    // TB Trickbox Instantiation
    //========================================================
    tb_trickbox u_tb_trickbox (

        .pclk                (pclk),
        .preset_n            (tb_apb_if.preset_n),

        // TB APB
        .psel                (tb_apb_if.psel),
        .penable             (tb_apb_if.penable),
        .pwrite              (tb_apb_if.pwrite),
        .paddr               (tb_apb_if.paddr),
        .pwdata              (tb_apb_if.pwdata),

        .prdata              (tb_apb_if.prdata),
        .pready              (tb_apb_if.pready),
        .pslverr             (tb_apb_if.pslverr),

        // TB Control
        .tb_enable           (tb_enable),
        .error_inject_enable (error_inject_enable),
        .simulation_mode     (simulation_mode),
        .tb_event_trigger    (tb_event_trigger),

        // Error Injection
        .error_type          (error_type),
        .error_target        (error_target),
        .error_trigger       (error_trigger),

        // Checker Control
        .checker_enable      (checker_enable),

        // TB Status
        .tb_model_active     (tb_model_active),
        .error_armed         (error_armed),
        .error_applied       (error_applied),
        .error_completed     (error_completed),
        .checker_status      (checker_status),
        .checker_error_count (checker_error_count)
    );

    //========================================================
    // Temporary TB Status Tie-Offs
    //
    // Replace these when implementing fault controller
    // and checker status logic.
    //========================================================
    assign tb_model_active    = 1'b0;
    assign error_armed        = 1'b0;
    assign error_applied      = 1'b0;
    assign error_completed    = 1'b0;
    assign checker_status     = '0;
    assign checker_error_count = '0;

    //========================================================
    // Clock Generation
    //========================================================
    initial begin
        pclk = 1'b0;
        forever #5 pclk = ~pclk;
    end

    //========================================================
    // Reset Generation
    //========================================================
    initial begin

        dut_apb_if.preset_n = 1'b0;
        tb_apb_if.preset_n  = 1'b0;

        `uvm_info("DATA_SYS_TB_TOP", "DUT/TB reset asserted", UVM_LOW)

        repeat (5) @(posedge pclk);

        dut_apb_if.preset_n = 1'b1;
        tb_apb_if.preset_n  = 1'b1;

        `uvm_info("DATA_SYS_TB_TOP", "DUT/TB reset deasserted", UVM_LOW)

    end

    //========================================================
    // Publish Virtual Interfaces and Start UVM
    //
    // Single initial block guarantees SET before run_test().
    //========================================================
    initial begin

        uvm_config_db#(virtual apb_if)::set(null, "uvm_test_top", "dut_apb_vif", dut_apb_if);
        uvm_config_db#(virtual apb_if)::set(null, "uvm_test_top", "tb_apb_vif", tb_apb_if);

        `uvm_info("DATA_SYS_TB_TOP", "DUT and TB APB virtual interfaces set into config_db", UVM_LOW)

        run_test();

    end

    //========================================================
    // FSDB Waveform Dump
    //========================================================
    initial begin

        string fsdb_file;

        if ($test$plusargs("WAVES")) begin

            if (!$value$plusargs("FSDB_FILE=%s", fsdb_file))
                fsdb_file = "waves/data_system_v3.fsdb";

            `uvm_info("DATA_SYS_TB_TOP", "Wave dumping ENABLED", UVM_LOW)
            `uvm_info("DATA_SYS_TB_TOP", $sformatf("FSDB file = %s", fsdb_file), UVM_LOW)

            $fsdbDumpfile(fsdb_file);
            $fsdbDumpvars(0, data_sys_tb_top);

        end
        else begin
            `uvm_info("DATA_SYS_TB_TOP", "Wave dumping DISABLED", UVM_LOW)
        end

    end

endmodule
