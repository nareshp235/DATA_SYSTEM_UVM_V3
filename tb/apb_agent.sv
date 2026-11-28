//============================================================
// File Name   : apb_agent.sv
// Description : Reusable APB Agent for Data System V3
//
// Purpose:
// - Supports ACTIVE and PASSIVE operating modes
// - ACTIVE  : Creates sequencer, driver and monitor
// - PASSIVE : Creates monitor only
// - Reused for DUT APB and TB APB interfaces
//
// V3 Instances:
// - dut_apb_agt -> DUT architectural registers
// - tb_apb_agt  -> TB simulation-only registers
//============================================================

class apb_agent extends uvm_agent;

    `uvm_component_utils(apb_agent)

    //--------------------------------------------------------
    // APB Agent Components
    //--------------------------------------------------------
    apb_sequencer sqr;
    apb_driver    drv;
    apb_monitor   mon;

    uvm_active_passive_enum is_active = UVM_ACTIVE;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_agent", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);

      if (!uvm_config_db#(uvm_active_passive_enum)::get(this, "", "is_active", is_active))
        `uvm_info(get_type_name(), "Agent mode not configured, defaulting to ACTIVE", UVM_LOW)

      // Monitor is always created
      mon = apb_monitor::type_id::create("mon", this);

      // Driver and sequencer only for ACTIVE agent
      if (is_active == UVM_ACTIVE) begin
        sqr = apb_sequencer::type_id::create("sqr", this);
        drv = apb_driver::type_id::create("drv", this);
      end

      `uvm_info(get_type_name(), $sformatf("Agent %s configured as %s", get_full_name(), is_active.name()), UVM_LOW)
    endfunction

    //========================================================
    // Connect Phase
    //========================================================
    function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);

      if (is_active == UVM_ACTIVE)
        drv.seq_item_port.connect(sqr.seq_item_export);

    endfunction

endclass
