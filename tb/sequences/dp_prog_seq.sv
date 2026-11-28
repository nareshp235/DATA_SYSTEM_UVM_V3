//============================================================
// File Name   : dp_prog_seq.sv
// Description : Data Processor programming/start sequence
//
// Purpose:
// - Programs DP_SRC_ADDR
// - Programs DP_LENGTH
// - Writes DP_CTRL.START
//============================================================

class dp_prog_seq extends uvm_sequence #(apb_txn);

    `uvm_object_utils(dp_prog_seq)

    bit [7:0]  src_addr;
    bit [15:0] length;

    function new(string name = "dp_prog_seq");
      super.new(name);
    endfunction

    task body();

      apb_write_seq wr_seq;

      `uvm_info("DP_SEQ", $sformatf("Starting Data Processor programming: SRC=%0d LENGTH=%0d", src_addr, length), UVM_LOW)

      // DP_SRC_REG_ADDR
      wr_seq = apb_write_seq::type_id::create("wr_dp_src");
      wr_seq.addr = `DP_SRC_REG_ADDR;
      wr_seq.data = {24'h0, src_addr};
      wr_seq.start(m_sequencer);

      // DP_LENGTH
      wr_seq = apb_write_seq::type_id::create("wr_dp_len");
      wr_seq.addr = `DP_LENGTH_REG_ADDR;
      wr_seq.data = {16'h0, length};
      wr_seq.start(m_sequencer);

      // DP_CTRL.START
      wr_seq = apb_write_seq::type_id::create("wr_dp_start");
      wr_seq.addr = `DP_CTRL_REG_ADDR;
      wr_seq.data = 32'h0000_0001;
      wr_seq.start(m_sequencer);

      `uvm_info("DP_PROG_SEQ", "Data Processor register programming completed", UVM_LOW)

    endtask

endclass
