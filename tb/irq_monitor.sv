//============================================================
// File Name   : irq_monitor.sv
// Description : IRQ monitor for DPU UVM environment V2
//
// Purpose:
// - Monitors DPU completion/error IRQ
// - Monitors Processor completion/error IRQ
// - Publishes IRQ events to scoreboard / subscribers
//============================================================

class irq_monitor extends uvm_monitor;

    `uvm_component_utils(irq_monitor)

    virtual apb_if vif;

    // Separate analysis ports for two IRQ sources
    uvm_analysis_port #(bit) dc_irq_ap;
    uvm_analysis_port #(bit) dp_irq_ap;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "irq_monitor", uvm_component parent = null);

      super.new(name, parent);

      dc_irq_ap = new("dc_irq_ap", this);
      dp_irq_ap = new("dp_irq_ap", this);

    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
            `uvm_fatal("IRQ_MON", "Unable to get virtual APB interface")

    endfunction

    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

	bit prev_dc_irq = 1'b0;
        bit prev_dp_irq = 1'b0;

        forever begin

            // Wait for IRQ assertion
            @(vif.mon_cb);

            if (!vif.mon_cb.preset_n) begin
                prev_dc_irq  = 1'b0;
                prev_dp_irq = 1'b0;
                continue;
            end

            // DC IRQ rising edge
            if (vif.mon_cb.dc_irq && !prev_dc_irq) begin
                `uvm_info("IRQ_MON", "DC IRQ asserted", UVM_LOW)
                dc_irq_ap.write(1'b1);
            end

            // DP IRQ rising edge
            if (vif.mon_cb.dp_irq && !prev_dp_irq) begin
                `uvm_info("IRQ_MON", "DP IRQ asserted", UVM_LOW)
                dp_irq_ap.write(1'b1);
            end

            prev_dc_irq = vif.mon_cb.dc_irq;
            prev_dp_irq = vif.mon_cb.dp_irq;

        end

    endtask

endclass
