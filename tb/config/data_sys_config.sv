//============================================================
// File Name   : data_sys_cfg.sv
// Description : UVM env configuration for Data System V3
//
// Purpose:
// - Configure DUT and TB APB agents
// - Enable/disable scoreboard and coverage
// - Enable/disable protocol and functional checkers
// - Configure TB error-injection support
// - Provide virtual interface handles
//
// Note:
// - UVM configuration only (simulation)
// - Does not represent DUT hardware registers
//============================================================

class data_sys_cfg extends uvm_object;

    `uvm_object_utils(data_sys_cfg)

    //========================================================
    // Virtual Interfaces
    //========================================================
    virtual apb_if dut_apb_vif;
    virtual apb_if tb_apb_vif;

    //========================================================
    // Agent Configuration
    //========================================================
    uvm_active_passive_enum dut_apb_mode;
    uvm_active_passive_enum tb_apb_mode;

    //========================================================
    // Environment Configuration
    //========================================================
    bit enable_scoreboard;
    bit enable_coverage;
    bit enable_checkers;
    bit enable_error_injection;

    //========================================================
    // Individual Checker Enables
    //========================================================
    bit enable_apb_checker;
    bit enable_dc_checker;
    bit enable_dp_checker;
    bit enable_calc_checker;
    bit enable_irq_checker;
    bit enable_sram_arb_checker;

    //========================================================
    // Constructor / Defaults
    //========================================================
    function new(string name = "data_sys_cfg");
      super.new(name);

      dut_apb_mode = UVM_ACTIVE;
      tb_apb_mode  = UVM_ACTIVE;

      enable_scoreboard       = 1;
      enable_coverage         = 1;
      enable_checkers         = 1;
      enable_error_injection  = 0;

      enable_apb_checker      = 1;
      enable_dc_checker       = 1;
      enable_dp_checker       = 1;
      enable_calc_checker     = 1;
      enable_irq_checker      = 1;
      enable_sram_arb_checker = 1;
    endfunction

endclass
