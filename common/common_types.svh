//============================================================
// File Name   : common_types.svh
// Description : Common FSM typedefs for Data System V3
//
// Blocks:
// - Data Controller
// - Data Processor
// - Data Calculator
//============================================================

`ifndef COMMON_TYPES_SVH
`define COMMON_TYPES_SVH

//============================================================
// Data Controller FSM
//============================================================
typedef enum logic [2:0] {
    DC_IDLE_STATE,
    DC_READ_STATE,
    DC_WRITE_STATE,
    DC_DONE_STATE,
    DC_ERROR_STATE
} dc_state_t;

//============================================================
// Data Processor FSM
//============================================================
//
// V3:
// - Reads data from SRAM0
// - Writes data into SRAM1
//============================================================
typedef enum logic [2:0] {
    DP_IDLE_STATE,
    DP_READ_STATE,
    DP_WRITE_STATE,
    DP_DONE_STATE,
    DP_ERROR_STATE
} dp_state_t;

//============================================================
// Data Calculator FSM
//============================================================
//
// CFG[0] = 0 -> ADD first two words
// CFG[0] = 1 -> SUBTRACT last two words
//============================================================
typedef enum logic [2:0] {
    CALC_IDLE_STATE,
    CALC_EXEC_STATE,
    CALC_DONE_STATE,
    CALC_ERROR_STATE
} calc_state_t;

`endif
