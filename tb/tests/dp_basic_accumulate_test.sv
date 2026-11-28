//============================================================
// File Name   : dp_basic_accumulate_test.sv
// Description : Basic accumulation test for Data Processor
//
// Test Flow:
// - Preload SRAM[20:23] with 1,2,3,4
// - Program DP SRC_ADDR = 20
// - Program DP LENGTH   = 4
// - Start Data Processor
// - Wait for DP IRQ
// - Read DP_RESULT
// - Verify accumulated result = 10
// - Clear DP IRQ
//============================================================

class dp_basic_accumulate_test extends data_sys_base_test;

    `uvm_component_utils(dp_basic_accumulate_test)

    function new(string name = "dp_basic_accumulate_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

      dp_prog_seq   dp_seq;
      apb_read_seq  rd_seq;
      apb_write_seq irq_clear_seq;

      uvm_hdl_data_t data;
      string path;
      bit [31:0] dp_result;

      phase.raise_objection(this);

      wait_for_reset_release();

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", "Starting DP basic accumulate test", UVM_LOW)

      //------------------------------------------------------
      // Preload SRAM:
      // mem[20] = 1
      // mem[21] = 2
      // mem[22] = 3
      // mem[23] = 4
      //------------------------------------------------------
      for (int i = 0; i < 4; i++) begin
        path = $sformatf("data_sys_tb_top.dut.u_sram_model.mem[%0d]", 20+i);
        data = i + 1;

        if (!uvm_hdl_deposit(path, data))
          `uvm_fatal("DP_BASIC_ACCUMULATE_TEST", $sformatf("Unable to initialize %s", path))
      end

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", "Preloaded SRAM[20:23] = 1,2,3,4", UVM_LOW)

      //------------------------------------------------------
      // Program and start Data Processor
      //------------------------------------------------------
      dp_seq = dp_prog_seq::type_id::create("dp_seq");
      dp_seq.src_addr = 8'd20;
      dp_seq.length   = 16'd4;

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", "Starting DP processing: SRC=20 LENGTH=4", UVM_LOW)

      dp_seq.start(env.apb_agt.sqr);

      //------------------------------------------------------
      // Wait for DP completion
      //------------------------------------------------------
      @(posedge vif.dp_irq);

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", "DP IRQ received - accumulation completed", UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      //------------------------------------------------------
      // Read DP RESULT
      //------------------------------------------------------
      rd_seq = apb_read_seq::type_id::create("rd_seq");
      rd_seq.addr = `DP_RESULT_REG_ADDR;
      rd_seq.start(env.apb_agt.sqr);

      dp_result = rd_seq.rdata;

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", $sformatf("DP RESULT read = %0d", dp_result), UVM_LOW)

      //------------------------------------------------------
      // Expected:
      // 1 + 2 + 3 + 4 = 10
      //------------------------------------------------------
      if (dp_result !== 32'd10)
        `uvm_error("DP_BASIC_ACCUMULATE_TEST", $sformatf("DP RESULT mismatch: actual=%0d expected=10", dp_result))
      else
        `uvm_info("DP_BASIC_ACCUMULATE_TEST", "DP RESULT PASS: 10", UVM_LOW)

      //------------------------------------------------------
      // Clear DP IRQ
      //------------------------------------------------------
      irq_clear_seq = apb_write_seq::type_id::create("dp_irq_clear_seq");
      irq_clear_seq.addr = `DP_IRQ_CLEAR_REG_ADDR;
      irq_clear_seq.data = 32'h0000_0001;
      irq_clear_seq.start(env.apb_agt.sqr);

      wait (vif.dp_irq == 1'b0);

      repeat (2)
        @(posedge vif.pclk);

      `uvm_info("DP_BASIC_ACCUMULATE_TEST", "DP basic accumulate test completed", UVM_LOW)

      phase.drop_objection(this);

    endtask

endclass
