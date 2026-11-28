//============================================================
// File Name   : common_defines.svh
// Description : Common project definitions for Data System V3
//
// V3 Architecture:
// - Data Controller : moves data within SRAM0
// - Data Processor  : moves/processes data SRAM0 -> SRAM1
// - Data Calculator : performs arithmetic on SRAM1 data
//============================================================

`ifndef COMMON_DEFINES_SVH
`define COMMON_DEFINES_SVH

//============================================================
// Common Parameters
//============================================================
`define ADDR_WIDTH   8
`define DATA_WIDTH   32
`define SRAM_DEPTH   256

//============================================================
// Data Controller Register Map
//============================================================
//
// 0x0000 : DC_SRC
// 0x0004 : DC_DST
// 0x0008 : DC_LENGTH
// 0x000C : DC_CTRL
// 0x0010 : DC_STATUS
// 0x0014 : DC_IRQ_STATUS
// 0x0018 : DC_IRQ_CLEAR
//============================================================

`define DC_SRC_REG_ADDR         16'h0000
`define DC_DST_REG_ADDR         16'h0004
`define DC_LENGTH_REG_ADDR      16'h0008
`define DC_CTRL_REG_ADDR        16'h000C
`define DC_STATUS_REG_ADDR      16'h0010
`define DC_IRQ_STATUS_REG_ADDR  16'h0014
`define DC_IRQ_CLEAR_REG_ADDR   16'h0018

// DC CTRL
`define DC_CTRL_START_BIT       0

// DC STATUS
`define DC_STATUS_BUSY_BIT      0
`define DC_STATUS_DONE_BIT      1
`define DC_STATUS_ERROR_BIT     2

// DC IRQ
`define DC_IRQ_STATUS_BIT       0
`define DC_IRQ_CLEAR_BIT        0

//============================================================
// Data Processor Register Map
//============================================================
//
// 0x0020 : DP_SRC        - SRAM0 source address
// 0x0024 : DP_DST        - SRAM1 destination address
// 0x0028 : DP_LENGTH
// 0x002C : DP_CTRL
// 0x0030 : DP_STATUS
// 0x0034 : DP_IRQ_STATUS
// 0x0038 : DP_IRQ_CLEAR
//============================================================

`define DP_SRC_REG_ADDR         16'h0020
`define DP_DST_REG_ADDR         16'h0024
`define DP_LENGTH_REG_ADDR      16'h0028
`define DP_CTRL_REG_ADDR        16'h002C
`define DP_STATUS_REG_ADDR      16'h0030
`define DP_IRQ_STATUS_REG_ADDR  16'h0034
`define DP_IRQ_CLEAR_REG_ADDR   16'h0038

// DP CTRL
`define DP_CTRL_START_BIT       0

// DP STATUS
`define DP_STATUS_BUSY_BIT      0
`define DP_STATUS_DONE_BIT      1
`define DP_STATUS_ERROR_BIT     2

// DP IRQ
`define DP_IRQ_STATUS_BIT       0
`define DP_IRQ_CLEAR_BIT        0

//============================================================
// Data Calculator Register Map
//============================================================
//
// 0x0040 : CALC_CFG
// 0x0044 : CALC_CTRL
// 0x0048 : CALC_STATUS
// 0x004C : CALC_RESULT
// 0x0050 : CALC_IRQ_STATUS
// 0x0054 : CALC_IRQ_CLEAR
//============================================================

`define CALC_CFG_REG_ADDR         16'h0040
`define CALC_CTRL_REG_ADDR        16'h0044
`define CALC_STATUS_REG_ADDR      16'h0048
`define CALC_RESULT_REG_ADDR      16'h004C
`define CALC_IRQ_STATUS_REG_ADDR  16'h0050
`define CALC_IRQ_CLEAR_REG_ADDR   16'h0054

// Calculator Configuration
//
// OP_SEL = 0 -> ADD first two words
// OP_SEL = 1 -> SUBTRACT last two words
//
`define CALC_CFG_OP_SEL_BIT       0

`define CALC_OP_ADD               1'b0
`define CALC_OP_SUB               1'b1

// Calculator CTRL
`define CALC_CTRL_START_BIT       0

// Calculator STATUS
`define CALC_STATUS_BUSY_BIT      0
`define CALC_STATUS_DONE_BIT      1
`define CALC_STATUS_ERROR_BIT     2

// Calculator IRQ
`define CALC_IRQ_STATUS_BIT       0
`define CALC_IRQ_CLEAR_BIT        0

`endif
