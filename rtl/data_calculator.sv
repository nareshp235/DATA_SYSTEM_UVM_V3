//============================================================
// File Name   : data_calculator.sv
// Description : Data Calculator for Data System V3
//
// Function:
// - Receives four 32-bit data words from SRAM1
// - Performs arithmetic based on CALC_CFG[0]
//
// Operation:
//   OP_SEL = 0 -> ADD data0 + data1
//   OP_SEL = 1 -> SUB data2 - data3
//
// Control:
// - START begins calculation
// - BUSY indicates calculation in progress
// - DONE/IRQ asserted after calculation
// - IRQ_CLEAR clears DONE/IRQ and returns to IDLE
//============================================================

`include "common_defines.svh"
`include "common_types.svh"

module data_calculator (

    input  logic                   clk,
    input  logic                   rst_n,

    //========================================================
    // Configuration / Control
    //========================================================
    input  logic                   op_sel,
    input  logic                   start,
    input  logic                   irq_clear,

    //========================================================
    // Input Data From SRAM1
    //========================================================
    input  logic [`DATA_WIDTH-1:0] data0,
    input  logic [`DATA_WIDTH-1:0] data1,
    input  logic [`DATA_WIDTH-1:0] data2,
    input  logic [`DATA_WIDTH-1:0] data3,

    //========================================================
    // Status / Result
    //========================================================
    output logic                   busy,
    output logic                   done,
    output logic                   error,
    output logic [`DATA_WIDTH-1:0] result,
    output logic                   irq

);

    //========================================================
    // FSM
    //========================================================
    calc_state_t current_state;
    calc_state_t next_state;

    //========================================================
    // State Name - Debug
    //========================================================
    function string state_name(calc_state_t state);
      case (state)
        CALC_IDLE_STATE  : state_name = "CALC_IDLE_STATE";
        CALC_EXEC_STATE  : state_name = "CALC_EXEC_STATE";
        CALC_DONE_STATE  : state_name = "CALC_DONE_STATE";
        CALC_ERROR_STATE : state_name = "CALC_ERROR_STATE";
        default          : state_name = "UNKNOWN_STATE";
      endcase
    endfunction

    //========================================================
    // FSM State Register
    //========================================================
    always_ff @(posedge clk or negedge rst_n) begin

      if (!rst_n)
        current_state <= CALC_IDLE_STATE;

      else begin

        if (current_state != next_state)
          $display("[CALC][FSM] TIME=%0t %s -> %s", $time, state_name(current_state), state_name(next_state));

        current_state <= next_state;

      end

    end

    //========================================================
    // FSM Next-State Logic
    //========================================================
    always_comb begin

      next_state = current_state;

      case (current_state)

        //----------------------------------------------------
        // IDLE
        //----------------------------------------------------
        CALC_IDLE_STATE: begin

          if (start)
            next_state = CALC_EXEC_STATE;
          else
            next_state = CALC_IDLE_STATE;

        end

        //----------------------------------------------------
        // EXECUTE
        //----------------------------------------------------
        CALC_EXEC_STATE: begin
          next_state = CALC_DONE_STATE;
        end

        //----------------------------------------------------
        // DONE
        //----------------------------------------------------
        CALC_DONE_STATE: begin

          if (irq_clear)
            next_state = CALC_IDLE_STATE;
          else
            next_state = CALC_DONE_STATE;

        end

        //----------------------------------------------------
        // ERROR
        //----------------------------------------------------
        CALC_ERROR_STATE: begin

          if (irq_clear)
            next_state = CALC_IDLE_STATE;
          else
            next_state = CALC_ERROR_STATE;

        end

        default: begin
          next_state = CALC_IDLE_STATE;
        end

      endcase

    end

    //========================================================
    // Calculator Sequential Logic
    //========================================================
    always_ff @(posedge clk or negedge rst_n) begin

      if (!rst_n) begin

        busy   <= 1'b0;
        done   <= 1'b0;
        error  <= 1'b0;
        result <= '0;
        irq    <= 1'b0;

      end
      else begin

        case (current_state)

          //--------------------------------------------------
          // IDLE
          //--------------------------------------------------
          CALC_IDLE_STATE: begin

            busy  <= 1'b0;
            done  <= 1'b0;
            error <= 1'b0;
            irq   <= 1'b0;

            if (start) begin

              busy <= 1'b1;

              $display("[CALC] START Received OP_SEL=%0b", op_sel);
              $display("[CALC] DATA0=%0d DATA1=%0d DATA2=%0d DATA3=%0d",
                       data0, data1, data2, data3);

            end

          end

          //--------------------------------------------------
          // EXECUTE
          //--------------------------------------------------
          CALC_EXEC_STATE: begin

            busy <= 1'b1;

            if (op_sel == `CALC_OP_ADD) begin

              result <= data0 + data1;

              $display("[CALC][ADD] TIME=%0t DATA0=%0d DATA1=%0d RESULT=%0d",
                       $time, data0, data1, data0 + data1);

            end
            else begin

              result <= data2 - data3;

              $display("[CALC][SUB] TIME=%0t DATA2=%0d DATA3=%0d RESULT=%0d",
                       $time, data2, data3, data2 - data3);

            end

          end

          //--------------------------------------------------
          // DONE
          //--------------------------------------------------
          CALC_DONE_STATE: begin

            busy <= 1'b0;
            done <= 1'b1;
            irq  <= 1'b1;

            if (irq_clear) begin

              done <= 1'b0;
              irq  <= 1'b0;

              $display("[CALC] IRQ_CLEAR received");

            end

          end

          //--------------------------------------------------
          // ERROR
          //--------------------------------------------------
          CALC_ERROR_STATE: begin

            busy  <= 1'b0;
            done  <= 1'b0;
            error <= 1'b1;
            irq   <= 1'b1;

            if (irq_clear) begin

              error <= 1'b0;
              irq   <= 1'b0;

              $display("[CALC] ERROR IRQ_CLEAR received");

            end

          end

          default: begin
          end

        endcase

      end

    end

endmodule
