package data_sys_tb_pkg;

     import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "common_defines.svh"

    `include "apb_txn.sv"
    `include "apb_sequencer.sv"
    `include "apb_driver.sv"
    `include "apb_monitor.sv"
    `include "apb_agent.sv"

    `include "irq_monitor.sv"
    `include "data_sys_scb.sv"
    `include "data_sys_env.sv"

    `include "sequences/apb_write_seq.sv"
    `include "sequences/apb_read_seq.sv"
    `include "sequences/dc_prog_seq.sv"
    `include "sequences/dp_prog_seq.sv"

    `include "tests/data_sys_base_test.sv"
    `include "tests/apb_write_test.sv"
    `include "tests/apb_readback_test.sv"
    `include "tests/dc_basic_transfer_test.sv"
    `include "tests/dp_basic_accumulate_test.sv"
    `include "tests/dc_dp_basic_chain_test.sv"

endpackage
