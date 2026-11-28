//============================================================
// File Name   : apb_write_test.sv
// Description : Basic APB register write test
//
// Purpose:
// - Verify basic APB write path
// - Program DC configuration registers
// - Exercise Sequence -> Sequencer -> Driver -> APB -> DUT
// - Monitor observes the same APB writes
//
// Note:
// - Does not start Data Controller operation
// - Only verifies basic register programming flow
//============================================================

class apb_write_test extends data_sys_base_test;

    `uvm_component_utils(apb_write_test)

    function new(string name = "apb_write_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);

      apb_write_seq wr_seq;

      phase.raise_objection(this);

      wait_for_reset_release();

      `uvm_info("APB_WRITE_TEST", "Starting APB write test", UVM_LOW)

      wr_seq = apb_write_seq::type_id::create("wr_seq");

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DC APB WRITES
      //------------------------------------------------------------------------------------------------------------------------------------

      // Write @ SRC_REG_ADDR with 0x10
      wr_seq.addr = `DC_SRC_REG_ADDR;
      wr_seq.data = 32'h0000_0010;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: SRC_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)
      wr_seq.start(env.apb_agt.sqr);  // wr_seq.start() is a blocking call, so the second write does not begin until the first one finishes.

      // Write @ DST_REG_ADDR with 0x20
      wr_seq.addr = `DC_DST_REG_ADDR;
      wr_seq.data = 32'h0000_0020;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: DST_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)
      wr_seq.start(env.apb_agt.sqr);

      // Write @ LENGTH_REG_ADDR with 4
      wr_seq.addr = `DC_LENGTH_REG_ADDR;
      wr_seq.data = 32'h0000_0004;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DC: LENGTH_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)
      wr_seq.start(env.apb_agt.sqr);

      //-----------------------------------------------------------------------------------------------------------------------------------
      // DP APB WRITES
      //------------------------------------------------------------------------------------------------------------------------------------

      // Write @ SRC_REG_ADDR with 0x20
      wr_seq.addr = `DP_SRC_REG_ADDR;
      wr_seq.data = 32'h0000_0020;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DP: SRC_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)
      wr_seq.start(env.apb_agt.sqr);  // wr_seq.start() is a blocking call, so the second write does not begin until the first one finishes.

      // Write @ LENGTH_REG_ADDR with 4
      wr_seq.addr = `DP_LENGTH_REG_ADDR;
      wr_seq.data = 32'h0000_0004;
      `uvm_info(get_type_name(), $sformatf("Starting APB WRITE @ DP: LENGTH_ADDR=0x%04h DATA=0x%08h", wr_seq.addr, wr_seq.data), UVM_LOW)
      wr_seq.start(env.apb_agt.sqr);


      repeat (2)
          @(posedge vif.pclk);

      `uvm_info("APB_WRITE_TEST", "APB write test completed", UVM_LOW)

      phase.drop_objection(this);

    endtask

endclass
