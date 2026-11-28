//============================================================
// File Name   : dc_dp_basic_chain_test.sv
// Description : Basic DC -> DP chained functional test
//
// Test Flow:
// - Initialize SRAM source data at address 10
// - DC copies 4 words from SRC=10 to DST=20
// - Wait for DC IRQ
// - Clear DC IRQ
// - DP processes 4 words starting from address 20
// - Wait for DP IRQ
// - Read DP_RESULT
// - Verify expected accumulated result = 10
// - Clear DP IRQ
//============================================================

class dc_dp_basic_chain_test extends data_sys_base_test;

    `uvm_component_utils(dc_dp_basic_chain_test)

    function new(string name = "dc_dp_basic_chain_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

      dc_prog_seq    dc_seq;
      dp_prog_seq    dp_seq;
      apb_write_seq  wr_seq;
      apb_read_seq   rd_seq;

      uvm_hdl_data_t data;
      string path;
      bit [31:0] dp_result;

      phase.raise_objection(this);

      wait_for_reset_release();

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "Starting DC -> DP basic chained test", UVM_LOW)

      //-------------------------------------------------------------------
      // 1. Initialize SRAM source data
      //
      // mem[10] = 1
      // mem[11] = 2
      // mem[12] = 3
      // mem[13] = 4
      //-------------------------------------------------------------------
      for (int i = 0; i < 4; i++) begin
        path = $sformatf("data_sys_tb_top.dut.u_sram_model.mem[%0d]", 10+i);
        data = i + 1;

        if (!uvm_hdl_deposit(path, data))
          `uvm_fatal("DC_DP_BASIC_CHAIN_TEST", $sformatf("Unable to initialize %s", path))
      end

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "Initialized SRAM[10:13] = 1,2,3,4", UVM_LOW)

      //-------------------------------------------------------------------
      // 2. Program and start Data Controller
      //-------------------------------------------------------------------
      dc_seq = dc_prog_seq::type_id::create("dc_seq");

      dc_seq.src_addr = 8'd10;
      dc_seq.dst_addr = 8'd20;
      dc_seq.length   = 16'd4;

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "Starting DC transfer SRC=10 DST=20 LENGTH=4", UVM_LOW)

      dc_seq.start(env.apb_agt.sqr);

      //-------------------------------------------------------------------
      // 3. Wait for DC completion IRQ
      //-------------------------------------------------------------------
      @(posedge vif.dc_irq);

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DC IRQ received - transfer completed", UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      //-------------------------------------------------------------------
      // 4. Clear DC IRQ
      //-------------------------------------------------------------------
      wr_seq = apb_write_seq::type_id::create("wr_seq");

      wr_seq.addr = `DC_IRQ_CLEAR_REG_ADDR;
      wr_seq.data = 32'h0000_0001;
      wr_seq.start(env.apb_agt.sqr);

      wait (vif.dc_irq == 1'b0);

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DC IRQ cleared", UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      //-------------------------------------------------------------------
      // 5. Program and start Data Processor
      //
      // DP processes copied data from SRAM[20:23]
      //-------------------------------------------------------------------
      dp_seq = dp_prog_seq::type_id::create("dp_seq");

      dp_seq.src_addr = 8'd20;
      dp_seq.length   = 16'd4;

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "Starting DP processing SRC=20 LENGTH=4", UVM_LOW)

      dp_seq.start(env.apb_agt.sqr);

      //-------------------------------------------------------------------
      // 6. Wait for DP completion IRQ
      //-------------------------------------------------------------------
      @(posedge vif.dp_irq);

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DP IRQ received - processing completed", UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      //-------------------------------------------------------------------
      // 7. Read DP RESULT
      //-------------------------------------------------------------------
      rd_seq = apb_read_seq::type_id::create("rd_seq");

      rd_seq.addr = `DP_RESULT_REG_ADDR;
      rd_seq.start(env.apb_agt.sqr);

      dp_result = rd_seq.rdata;

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", $sformatf("DP RESULT read = %0d", dp_result), UVM_LOW)

      //-------------------------------------------------------------------
      // 8. Check expected result
      //
      // 1 + 2 + 3 + 4 = 10
      //-------------------------------------------------------------------
      if (dp_result !== 32'd10)
        `uvm_error("DC_DP_BASIC_CHAIN_TEST", $sformatf("DP RESULT mismatch: actual=%0d expected=10", dp_result))
      else
        `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DP RESULT PASS: 10", UVM_LOW)

      //-------------------------------------------------------------------
      // 9. Clear DP IRQ
      //-------------------------------------------------------------------
      wr_seq.addr = `DP_IRQ_CLEAR_REG_ADDR;
      wr_seq.data = 32'h0000_0001;
      wr_seq.start(env.apb_agt.sqr);

      wait (vif.dp_irq == 1'b0);

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DP IRQ cleared", UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      `uvm_info("DC_DP_BASIC_CHAIN_TEST", "DC -> DP basic chained test completed", UVM_LOW)

      phase.drop_objection(this);

    endtask

endclass
