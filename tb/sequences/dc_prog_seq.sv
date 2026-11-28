//============================================================
// File Name   : dc_prog_seq.sv
// Description : DC programming/start sequence
//
// Purpose:
// - Programs DPU SRC_ADDR
// - Programs DPU DST_ADDR
// - Programs DPU LENGTH
// - Writes CTRL.START
//============================================================

class dc_prog_seq extends uvm_sequence #(apb_txn);

    `uvm_object_utils(dc_prog_seq)

    //--------------------------------------------------------
    // Transfer Configuration
    //--------------------------------------------------------
    bit [7:0]  src_addr;
    bit [7:0]  dst_addr;
    bit [15:0] length;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dc_prog_seq");
      super.new(name);
    endfunction

    //========================================================
    // Sequence Body
    //========================================================
    task body();

        apb_write_seq wr_seq;

        `uvm_info("DC_PROG_SEQ",  $sformatf("Starting DC programming: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length), UVM_LOW)

        //----------------------------------------------------
        // 1. Program SRC_ADDR
        //----------------------------------------------------
        wr_seq = apb_write_seq::type_id::create("wr_src");
        wr_seq.addr = `DC_SRC_REG_ADDR;
        wr_seq.data = {24'h0, src_addr};
        wr_seq.start(m_sequencer);

        //----------------------------------------------------
        // 2. Program DST_ADDR
        //----------------------------------------------------
        wr_seq = apb_write_seq::type_id::create("wr_dst");
        wr_seq.addr = `DC_DST_REG_ADDR;
        wr_seq.data = {24'h0, dst_addr};
        wr_seq.start(m_sequencer);

        //----------------------------------------------------
        // 3. Program LENGTH
        //----------------------------------------------------
        wr_seq = apb_write_seq::type_id::create("wr_len");
        wr_seq.addr = `DC_LENGTH_REG_ADDR;
        wr_seq.data = {16'h0, length};
        wr_seq.start(m_sequencer);

        //----------------------------------------------------
        // 4. Start DPU
        //----------------------------------------------------
        wr_seq = apb_write_seq::type_id::create("wr_start");
        wr_seq.addr = `DC_CTRL_REG_ADDR;
        wr_seq.data = 32'h0000_0001;
        wr_seq.start(m_sequencer);

        `uvm_info("DC_PROG_SEQ", "DC register programming completed", UVM_LOW)

    endtask

endclass
