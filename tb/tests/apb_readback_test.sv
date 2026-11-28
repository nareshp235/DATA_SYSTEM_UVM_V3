//============================================================
// File Name   : apb_readback_test.sv
// Description : Basic APB register readback test
//
// Purpose:
// - Program DC and DP configuration registers
// - Read back the programmed values through APB
// - Verify APB write/read register path
// - Exercise Write Sequence -> Driver -> DUT
// - Exercise DUT -> Monitor -> Read Sequence/Test
//
// Note:
// - Does not start DC or DP operation
// - Verifies only configuration register readback
//============================================================

class apb_readback_test extends data_sys_base_test;

    `uvm_component_utils(apb_readback_test)

    function new(string name = "apb_readback_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

      apb_write_seq wr_seq;
      apb_read_seq  rd_seq;

      phase.raise_objection(this);

      wait_for_reset_release();

      `uvm_info("APB_READBACK_TEST", "Starting APB readback test", UVM_LOW)

      wr_seq = apb_write_seq::type_id::create("wr_seq");
      rd_seq = apb_read_seq ::type_id::create("rd_seq");

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DC APB WRITES
      //------------------------------------------------------------------------------------------------------------------------------------

      // Write SRC_REG_ADDR = 0x10
      wr_seq.addr = `DC_SRC_REG_ADDR;
      wr_seq.data = 32'h0000_0010;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: SRC_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)

      wr_seq.start(env.apb_agt.sqr);

      // Write DST_REG_ADDR = 0x20
      wr_seq.addr = `DC_DST_REG_ADDR;
      wr_seq.data = 32'h0000_0020;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: DST_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)

      wr_seq.start(env.apb_agt.sqr);

      // Write LENGTH_REG_ADDR = 4
      wr_seq.addr = `DC_LENGTH_REG_ADDR;
      wr_seq.data = 32'h0000_0004;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: LENGTH_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)

      wr_seq.start(env.apb_agt.sqr);

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DC APB READBACK
      //------------------------------------------------------------------------------------------------------------------------------------

      // Read SRC_REG_ADDR
      rd_seq.addr = `DC_SRC_REG_ADDR;
      `uvm_info(get_type_name(), $sformatf("Starting APB READ @ DC: SRC_ADDR=0x%04h", rd_seq.addr), UVM_LOW)
      rd_seq.start(env.apb_agt.sqr);

      if (rd_seq.rdata !== 32'h0000_0010)
        `uvm_error("APB_READBACK_TEST", $sformatf("DC SRC readback mismatch: actual=0x%08h expected=0x00000010", rd_seq.rdata))
      else
        `uvm_info("APB_READBACK_TEST", $sformatf("DC SRC readback PASS: 0x%08h", rd_seq.rdata), UVM_LOW)

      // Read DST_REG_ADDR
      rd_seq.addr = `DC_DST_REG_ADDR;
      `uvm_info(get_type_name(), $sformatf("Starting APB READ @ DC: DST_ADDR=0x%04h", rd_seq.addr), UVM_LOW)
      rd_seq.start(env.apb_agt.sqr);

      if (rd_seq.rdata !== 32'h0000_0020)
        `uvm_error("APB_READBACK_TEST", $sformatf("DC DST readback mismatch: actual=0x%08h expected=0x00000020", rd_seq.rdata))
      else
        `uvm_info("APB_READBACK_TEST", $sformatf("DC DST readback PASS: 0x%08h", rd_seq.rdata), UVM_LOW)

      // Read LENGTH_REG_ADDR
      rd_seq.addr = `DC_LENGTH_REG_ADDR;
      `uvm_info(get_type_name(), $sformatf("Starting APB READ @ DC: LENGTH_ADDR=0x%04h", rd_seq.addr), UVM_LOW)
      rd_seq.start(env.apb_agt.sqr);

      if (rd_seq.rdata !== 32'h0000_0004)
        `uvm_error("APB_READBACK_TEST", $sformatf("DC LENGTH readback mismatch: actual=0x%08h expected=0x00000004", rd_seq.rdata))
      else
        `uvm_info("APB_READBACK_TEST", $sformatf("DC LENGTH readback PASS: 0x%08h", rd_seq.rdata), UVM_LOW)

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DP APB WRITES
      //------------------------------------------------------------------------------------------------------------------------------------

      // Write SRC_REG_ADDR = 0x20
      wr_seq.addr = `DP_SRC_REG_ADDR;
      wr_seq.data = 32'h0000_0020;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DP: SRC_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)

      wr_seq.start(env.apb_agt.sqr);

      // Write LENGTH_REG_ADDR = 4
      wr_seq.addr = `DP_LENGTH_REG_ADDR;
      wr_seq.data = 32'h0000_0004;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DP: LENGTH_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)

      wr_seq.start(env.apb_agt.sqr);

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DP APB READBACK
      //------------------------------------------------------------------------------------------------------------------------------------

      // Read SRC_REG_ADDR
      rd_seq.addr = `DP_SRC_REG_ADDR;
      `uvm_info(get_type_name(), $sformatf("Starting APB READ @ DP: SRC_ADDR=0x%04h", rd_seq.addr), UVM_LOW)
      rd_seq.start(env.apb_agt.sqr);

      if (rd_seq.rdata !== 32'h0000_0020)
        `uvm_error("APB_READBACK_TEST", $sformatf("DP SRC readback mismatch: actual=0x%08h expected=0x00000020", rd_seq.rdata))
      else
        `uvm_info("APB_READBACK_TEST", $sformatf("DP SRC readback PASS: 0x%08h", rd_seq.rdata), UVM_LOW)

      // Read LENGTH_REG_ADDR
      rd_seq.addr = `DP_LENGTH_REG_ADDR;
      `uvm_info(get_type_name(), $sformatf("Starting APB READ @ DP: LENGTH_ADDR=0x%04h", rd_seq.addr), UVM_LOW)
      rd_seq.start(env.apb_agt.sqr);

      if (rd_seq.rdata !== 32'h0000_0004)
        `uvm_error("APB_READBACK_TEST", $sformatf("DP LENGTH readback mismatch: actual=0x%08h expected=0x00000004", rd_seq.rdata))
      else
        `uvm_info("APB_READBACK_TEST", $sformatf("DP LENGTH readback PASS: 0x%08h", rd_seq.rdata), UVM_LOW)

      repeat (2)
        @(posedge vif.pclk);

      `uvm_info("APB_READBACK_TEST", "APB readback test completed", UVM_LOW)

      phase.drop_objection(this);

    endtask

endclass
