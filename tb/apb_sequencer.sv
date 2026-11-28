//============================================================
// File Name   : apb_sequencer.sv
// Description : APB sequencer
//
// Purpose:
// - Arbitrates APB transactions from sequences
// - Sends APB sequence items to the APB driver
// - Used for both DPU and Processor register accesses
//============================================================

class apb_sequencer extends uvm_sequencer #(apb_txn);

    //--------------------------------------------------------
    // UVM Factory Registration
    //--------------------------------------------------------
    `uvm_component_utils(apb_sequencer)

    //--------------------------------------------------------
    // Constructor
    //--------------------------------------------------------
    function new(string name = "apb_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
