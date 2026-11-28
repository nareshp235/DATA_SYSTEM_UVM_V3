//============================================================
// File Name   : dc_basic_transfer_test.sv
// Description : Basic valid transfer test for Data Controller
//
// Test Flow:
// - Initialize source SRAM
// - Program DC SRC/DST/LENGTH
// - Start Data Controller
// - Wait for DC IRQ
// - Scoreboard checks destination SRAM
// - Clear DC IRQ
//============================================================

class dc_basic_transfer_test extends data_sys_base_test;

    `uvm_component_utils(dc_basic_transfer_test)

    function new(string name = "dc_basic_transfer_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

      dc_prog_seq    dc_seq;
      apb_write_seq  irq_clear_seq;

      uvm_hdl_data_t data;
      string path;

      phase.raise_objection(this);

      wait_for_reset_release();

      `uvm_info("DC_BASIC_TRANSFER_TEST", "Starting DC basic transfer test", UVM_LOW)

      // Initialize source SRAM:
      // mem[0] = 10, mem[1] = 20, mem[2] = 30, mem[3] = 40
      for (int i = 0; i < 4; i++) begin
        path = $sformatf("data_sys_tb_top.dut.u_sram_model.mem[%0d]", i);
        data = (i + 1) * 10;

        if (!uvm_hdl_deposit(path, data))
          `uvm_fatal("DC_BASIC_TRANSFER_TEST", $sformatf("Unable to initialize %s", path))
      end

      `uvm_info("DC_BASIC_TRANSFER_TEST", "Source SRAM initialized with 10,20,30,40", UVM_LOW)

      // Program and start Data Controller
      dc_seq = dc_prog_seq::type_id::create("dc_seq");
      dc_seq.src_addr = 8'd0;
      dc_seq.dst_addr = 8'd16;
      dc_seq.length   = 16'd4;

      `uvm_info("DC_BASIC_TRANSFER_TEST", "Starting DC transfer: SRC=0 DST=16 LENGTH=4", UVM_LOW)

      dc_seq.start(env.apb_agt.sqr);

      // Wait for transfer completion
      @(posedge vif.dc_irq);

      `uvm_info("DC_BASIC_TRANSFER_TEST", "DC IRQ received - transfer completed", UVM_LOW)

      // Allow scoreboard to check destination SRAM
      repeat (2)
        @(posedge vif.pclk);

      // Clear DC IRQ
      irq_clear_seq = apb_write_seq::type_id::create("dc_irq_clear_seq");
      irq_clear_seq.addr = `DC_IRQ_CLEAR_REG_ADDR;
      irq_clear_seq.data = 32'h0000_0001;
      irq_clear_seq.start(env.apb_agt.sqr);

      wait (vif.dc_irq == 1'b0);

      repeat (2)
        @(posedge vif.pclk);

      `uvm_info("DC_BASIC_TRANSFER_TEST", "DC basic transfer test completed", UVM_LOW)

      phase.drop_objection(this);

    endtask

endclass
