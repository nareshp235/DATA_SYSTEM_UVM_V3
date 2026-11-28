//============================================================
// File Name   : sram_model.sv
// Description : Generic 256 x 32-bit SRAM model for V3
//
// Features:
// - Single synchronous write port
// - Four combinational read ports
//
// Usage:
// - SRAM0:
//     DC/DP use primary read port
//     additional read ports remain unused
//
// - SRAM1:
//     DP writes through write port
//     Data Calculator reads 4 words in parallel
//
// Note:
// - Memory contents are not cleared on reset
// - TB can preload SRAM using backdoor access
//============================================================

`include "common_defines.svh"

module sram_model (

    input  logic                     clk,
    input  logic                     rst_n,

    // Write Port
    input  logic                     we,
    input  logic [`ADDR_WIDTH-1:0]   waddr,
    input  logic [`DATA_WIDTH-1:0]   wdata,

    // Read Port 0
    input  logic [`ADDR_WIDTH-1:0]   raddr,
    output logic [`DATA_WIDTH-1:0]   rdata,

    // Read Port 1
    input  logic [`ADDR_WIDTH-1:0] raddr1,
    output logic [`DATA_WIDTH-1:0] rdata1,

    // Read Port 2
    input  logic [`ADDR_WIDTH-1:0] raddr2,
    output logic [`DATA_WIDTH-1:0] rdata2,

    // Read Port 3
    input  logic [`ADDR_WIDTH-1:0] raddr3,
    output logic [`DATA_WIDTH-1:0] rdata3
);

    //--------------------------------------------------------
    // Memory Array
    //--------------------------------------------------------
    logic [`DATA_WIDTH-1:0] mem [0:`SRAM_DEPTH-1];

    //--------------------------------------------------------
    // Synchronous Write
    //--------------------------------------------------------
    always_ff @(posedge clk) begin

      if (we) begin
        mem[waddr] <= wdata;
        $display("[SRAM][WRITE] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, waddr, wdata);
      end

    end

    //--------------------------------------------------------
    // Combinational Read Ports
    //--------------------------------------------------------
    always_comb begin

      rdata  = mem[raddr];
      rdata1 = mem[raddr1];
      rdata2 = mem[raddr2];
      rdata3 = mem[raddr3];

    end

endmodule
