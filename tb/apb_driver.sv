//============================================================
// File Name   : apb_driver.sv
// Description : APB driver
//
// Purpose:
// - Receives APB transactions from sequencer
// - Converts transaction fields into APB pin activity
// - Supports APB read and write transfers
// - Used for both DC and DP register accesses
//============================================================

class apb_driver extends uvm_driver #(apb_txn);

    `uvm_component_utils(apb_driver)

    //========================================================
    // Virtual Interface
    //========================================================
    virtual apb_if vif;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
          `uvm_fatal("APB_DRV", "Unable to get virtual APB interface")
        end
    endfunction

    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

      initialize_bus();

      forever begin

        // Wait until reset is released
        wait (vif.preset_n == 1'b1);

        // Get next transaction from sequencer
        seq_item_port.get_next_item(req);

        // Drive READ or WRITE
        if (req.write)
            drive_write(req);
        else
            drive_read(req);

        // Inform sequencer transaction is complete
        seq_item_port.item_done();
      end

    endtask

    //========================================================
    // Initialize APB Bus
    //========================================================
    task initialize_bus();

        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;

        vif.drv_cb.paddr   <= '0;
        vif.drv_cb.pwdata  <= '0;

    endtask

    //========================================================
    // APB WRITE
    //========================================================
    task drive_write(apb_txn tr);

         `uvm_info("APB_DRV", $sformatf("WRITE request received addr=0x%04h data=0x%08h", tr.addr, tr.data), UVM_LOW)

        // APB SETUP phase
        @(vif.drv_cb);

        vif.drv_cb.psel    <= 1'b1;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b1;

        vif.drv_cb.paddr   <= tr.addr;
        vif.drv_cb.pwdata  <= tr.data;

	 `uvm_info("APB_DRV", $sformatf("WRITE SETUP addr=0x%04h data=0x%08h", tr.addr, tr.data), UVM_LOW)

        // APB ACCESS phase
        @(vif.drv_cb);

        vif.drv_cb.penable <= 1'b1;

	`uvm_info("APB_DRV", $sformatf("WRITE ACCESS addr=0x%04h data=0x%08h", tr.addr, tr.data), UVM_LOW)

        // Wait until slave is ready (for PREADY)
        do begin
            @(vif.drv_cb);
        end while (!vif.drv_cb.pready);

        // Capture APB error response
        tr.slverr = vif.drv_cb.pslverr;

	`uvm_info("APB_DRV", $sformatf("WRITE addr=0x%04h rdata=0x%08h slverr=%0b", tr.addr, tr.data, tr.slverr), UVM_MEDIUM)

        // Return bus to IDLE
        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;

    endtask

    //========================================================
    // APB READ
    //========================================================
    task drive_read(apb_txn tr);

        // APB SETUP phase
        @(vif.drv_cb);

        vif.drv_cb.psel    <= 1'b1;
        vif.drv_cb.penable <= 1'b0;
        vif.drv_cb.pwrite  <= 1'b0;

        vif.drv_cb.paddr   <= tr.addr;
	vif.drv_cb.pwdata  <= '0;

        // APB ACCESS phase
        @(vif.drv_cb);

        vif.drv_cb.penable <= 1'b1;

        // Wait until slave is ready (for PREADY)
        do begin
            @(vif.drv_cb);
        end
        while (!vif.drv_cb.pready);

        // Capture DUT read response
        tr.rdata  = vif.drv_cb.prdata;
        tr.slverr = vif.drv_cb.pslverr;

        `uvm_info("APB_DRV", $sformatf("READ addr=0x%04h rdata=0x%08h slverr=%0b", tr.addr, tr.rdata, tr.slverr), UVM_MEDIUM)

        // Return bus to idle
        vif.drv_cb.psel    <= 1'b0;
        vif.drv_cb.penable <= 1'b0;

    endtask

endclass
