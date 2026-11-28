//============================================================
// File Name   : apb_write_seq.sv
// Description : Simple APB write sequence
//               Generic APB write sequence for DPU V2
//
// Purpose:
// - Generates one APB write transaction
// - Used for both DPU and Processor register programming
//============================================================

class apb_write_seq extends uvm_sequence #(apb_txn);

    `uvm_object_utils(apb_write_seq)

    //--------------------------------------------------------
    // Transaction fields supplied by caller
    //--------------------------------------------------------
    bit [15:0] addr;
    bit [31:0] data;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_write_seq");
      super.new(name);
    endfunction

    //========================================================
    // Sequence Body
    //========================================================
    task body();

      apb_txn tr;

      //----------------------------------------------------
      // Create transaction
      //----------------------------------------------------
      tr = apb_txn::type_id::create("tr");

      //----------------------------------------------------
      // Request ownership of sequencer/driver
      //----------------------------------------------------
      start_item(tr);

      //----------------------------------------------------
      // Fill APB transaction
      //----------------------------------------------------
      tr.write = 1'b1;
      tr.addr  = addr;
      tr.data  = data;

      //----------------------------------------------------
      // Send transaction to driver
      //----------------------------------------------------
      finish_item(tr);

      `uvm_info("APB_WRITE_SEQ", $sformatf("Generated WRITE addr=0x%04h data=0x%08h", addr, data), UVM_MEDIUM)

    endtask

endclass
