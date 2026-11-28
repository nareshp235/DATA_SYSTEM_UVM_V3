//============================================================
// File Name   : data_sys_env.sv
// Description : Data System V3 UVM Environment
//
// Purpose:
// - Creates two independent APB agents
// - Configures DUT/TB APB virtual interfaces
// - Creates IRQ monitor, scoreboard and coverage
// - Connects analysis ports to subscribers
//============================================================

class data_sys_env extends uvm_env;

    `uvm_component_utils(data_sys_env)

    // Agents
    apb_agent dut_apb_agt;
    apb_agent tb_apb_agt;

    // Verification components
    irq_monitor  irq_mon;
    data_sys_scb scb;
    data_sys_cov cov;

    // Configuration
    data_sys_cfg cfg;

    function new(string name = "data_sys_env", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);

      if (!uvm_config_db#(data_sys_cfg)::get(this, "", "cfg", cfg))
        `uvm_fatal(get_type_name(), "Configuration object not found")

      // DUT APB virtual interface
      uvm_config_db#(virtual apb_if)::set(this, "dut_apb_agt*", "vif", cfg.dut_apb_vif);

      // TB APB virtual interface
      uvm_config_db#(virtual apb_if)::set(this, "tb_apb_agt*", "vif", cfg.tb_apb_vif);

      // Active/passive configuration
      uvm_config_db#(uvm_active_passive_enum)::set(this, "dut_apb_agt", "is_active", cfg.dut_apb_mode);
      uvm_config_db#(uvm_active_passive_enum)::set(this, "tb_apb_agt", "is_active", cfg.tb_apb_mode);

      // Create two APB agents
      dut_apb_agt = apb_agent::type_id::create("dut_apb_agt", this);
      tb_apb_agt  = apb_agent::type_id::create("tb_apb_agt", this);

      // IRQ monitor observes DUT
      uvm_config_db#(virtual apb_if)::set(this, "irq_mon", "vif", cfg.dut_apb_vif);
      irq_mon = irq_monitor::type_id::create("irq_mon", this);

      // Scoreboard
      if (cfg.enable_scoreboard)
        scb = data_sys_scb::type_id::create("scb", this);

      // Coverage
      if (cfg.enable_coverage)
        cov = data_sys_cov::type_id::create("cov", this);

      `uvm_info(get_type_name(), "Data System V3 environment created", UVM_LOW)
    endfunction

    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);

      // DUT APB monitor -> Scoreboard
      if (scb != null) begin
        dut_apb_agt.mon.ap.connect(scb.apb_imp);
        irq_mon.dc_irq_ap.connect(scb.dc_irq_imp);
        irq_mon.dp_irq_ap.connect(scb.dp_irq_imp);
        irq_mon.calc_irq_ap.connect(scb.calc_irq_imp);
      end

      // DUT APB monitor -> Coverage
      if (cov != null)
        dut_apb_agt.mon.ap.connect(cov.analysis_export);

    endfunction

endclass
