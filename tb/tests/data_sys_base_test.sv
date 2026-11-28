//============================================================
// File Name   : data_sys_base_test.sv
// Description : Base test for Data System V3
//
// Purpose:
// - Creates UVM configuration object cfg
// - Gets DUT/TB APB virtual interfaces from UVM config db
// - SET cfg into config_db
// - Passes configuration to environment
// - Creates Data System environment
// - Provides common reset synchronization
//============================================================

class data_sys_base_test extends uvm_test;

    `uvm_component_utils(data_sys_base_test)

    data_sys_cfg cfg;
    data_sys_env env;

    function new(string name = "data_sys_base_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);

      super.build_phase(phase);

      // Create configuration object
      cfg = data_sys_cfg::type_id::create("cfg");

      // Get DUT APB virtual interface
      if (!uvm_config_db#(virtual apb_if)::get(this, "", "dut_apb_vif", cfg.dut_apb_vif))
        `uvm_fatal(get_type_name(), "DUT APB virtual interface not found")

      // Get TB APB virtual interface
      if (!uvm_config_db#(virtual apb_if)::get(this, "", "tb_apb_vif", cfg.tb_apb_vif))
        `uvm_fatal(get_type_name(), "TB APB virtual interface not found")

      // SET & Pass configuration object to environment
      uvm_config_db#(data_sys_cfg)::set(this, "env", "cfg", cfg);

      // Create environment object
      env = data_sys_env::type_id::create("env", this);

      `uvm_info(get_type_name(), "Configuration created & passed to environment", UVM_LOW)

    endfunction

    task wait_for_reset_release();

      `uvm_info(get_type_name(), "Waiting for reset deassertion...", UVM_LOW)

      wait (cfg.dut_apb_vif.preset_n == 1'b1);
      repeat (2) @(posedge cfg.dut_apb_vif.pclk);
      `uvm_info(get_type_name(), "Reset released - test stimulus can start", UVM_LOW)

    endtask

endclass
