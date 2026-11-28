//============================================================
// File Name   : apb_slave_reg.sv
// Description : APB register block for Data System V3
//
// Purpose:
// - Software-visible interface for DC, DP and Calculator
// - Stores configuration registers
// - Generates START / IRQ_CLEAR one-cycle pulses
// - Exposes HW status/result through APB reads
//
// Register Behavior:
// - SRC/DST/LENGTH/CFG retain values until rewritten/reset
// - START/IRQ_CLEAR are one-cycle command pulses
// - STATUS/RESULT/IRQ_STATUS reflect hardware outputs
//============================================================

`include "common_defines.svh"

module apb_slave_reg (

    input  logic         pclk,
    input  logic         preset_n,

    //========================================================
    // APB Interface
    //========================================================
    input  logic         psel,
    input  logic         penable,
    input  logic         pwrite,
    input  logic [15:0]  paddr,
    input  logic [31:0]  pwdata,

    output logic [31:0]  prdata,
    output logic         pready,
    output logic         pslverr,

    //========================================================
    // DC Configuration / Control Outputs
    //========================================================
    output logic [7:0]   dc_src_addr,
    output logic [7:0]   dc_dst_addr,
    output logic [15:0]  dc_length,

    output logic         dc_start,

    output logic         dc_irq_clear,

    //========================================================
    // DC Status Inputs
    //========================================================
    input  logic         dc_busy,
    input  logic         dc_done,
    input  logic         dc_error,

    input  logic         dc_irq_status,

    //========================================================
    // DP Configuration / Control Outputs
    //========================================================
    output logic [7:0]   dp_src_addr,
    output logic [7:0]   dp_dst_addr,
    output logic [15:0]  dp_length,

    output logic         dp_start,

    output logic         dp_irq_clear,

    //========================================================
    // DP Status Inputs
    //========================================================
    input  logic         dp_busy,
    input  logic         dp_done,
    input  logic         dp_error,

    input  logic         dp_irq_status,

    //--------------------------------------------------------
    // Calculator Configuration / Control Outputs
    //--------------------------------------------------------
    output logic         calc_op_sel,
    output logic         calc_start,
    output logic         calc_irq_clear,

    //--------------------------------------------------------
    // Calculator Status Inputs
    //--------------------------------------------------------
    input  logic         calc_busy,
    input  logic         calc_done,
    input  logic         calc_error,

    input  logic [31:0]  calc_result,

    input  logic         calc_irq_status

);

    //========================================================
    // Configuration Registers
    //========================================================

    logic [7:0]  dc_src_addr_reg;
    logic [7:0]  dc_dst_addr_reg;
    logic [15:0] dc_length_reg;

    logic [7:0]  dp_src_addr_reg;
    logic [7:0]  dp_dst_addr_reg;
    logic [15:0] dp_length_reg;

    logic        calc_op_sel_reg;

    //========================================================
    // Control Pulse Registers
    //========================================================

    logic dc_start_reg;
    logic dc_irq_clear_reg;

    logic dp_start_reg;
    logic dp_irq_clear_reg;

    logic calc_start_reg;
    logic calc_irq_clear_reg;

    //========================================================
    // APB Response
    //========================================================

    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    //========================================================
    // Configuration Outputs
    //========================================================

    assign dc_src_addr = dc_src_addr_reg;
    assign dc_dst_addr = dc_dst_addr_reg;
    assign dc_length   = dc_length_reg;

    assign dp_src_addr = dp_src_addr_reg;
    assign dp_dst_addr = dp_dst_addr_reg;
    assign dp_length   = dp_length_reg;

    assign calc_op_sel = calc_op_sel_reg;

    //========================================================
    // Control Pulse Outputs
    //========================================================

    assign dc_start     = dc_start_reg;
    assign dc_irq_clear = dc_irq_clear_reg;

    assign dp_start     = dp_start_reg;
    assign dp_irq_clear = dp_irq_clear_reg;

    assign calc_start     = calc_start_reg;
    assign calc_irq_clear = calc_irq_clear_reg;

    //========================================================
    // Registers APB WRITE Logic
    //========================================================

    always_ff @(posedge pclk or negedge preset_n) begin  // {

      if (!preset_n) begin

        // Configuration registers
        dc_src_addr_reg <= '0;
        dc_dst_addr_reg <= '0;
        dc_length_reg   <= '0;

        dp_src_addr_reg <= '0;
	dp_dst_addr_reg <= '0;
        dp_length_reg   <= '0;

	// Calculator configuration
        calc_op_sel_reg <= `CALC_OP_ADD;

        // Control pulses
	// When reset is asserted, make sure none of the
	// hardware receives a START or IRQ_CLEAR command
        dc_start_reg     <= 1'b0;
        dc_irq_clear_reg <= 1'b0;

        dp_start_reg     <= 1'b0;
        dp_irq_clear_reg <= 1'b0;

	calc_start_reg     <= 1'b0;
        calc_irq_clear_reg <= 1'b0;

      end

      else begin  // {

        // Pulse-type controls default LOW every cycle
        dc_start_reg      <= 1'b0;
        dc_irq_clear_reg  <= 1'b0;

        dp_start_reg      <= 1'b0;
        dp_irq_clear_reg  <= 1'b0;

	calc_start_reg     <= 1'b0;
        calc_irq_clear_reg <= 1'b0;

        //------------------------------------------------
        // APB Registers WRITE Logic
        //------------------------------------------------
        if (psel && penable && pwrite) begin

           $display("[APB_SLAVE_REG][WRITE] TIME=%0t ADDR=0x%04h DATA=0x%08h", $time, paddr, pwdata);

           case (paddr)

              // Data Controller Registers
              `DC_SRC_REG_ADDR: begin
                  dc_src_addr_reg <= pwdata[7:0];
                  $display("[APB_SLAVE_REG][DC] SRC_REG_ADDR programmed = %0d", pwdata[7:0]);
              end

              `DC_DST_REG_ADDR: begin
                  dc_dst_addr_reg <= pwdata[7:0];
                  $display("[APB_SLAVE_REG][DC] DST_REG_ADDR programmed = %0d", pwdata[7:0]);
              end

              `DC_LENGTH_REG_ADDR: begin
                  dc_length_reg <= pwdata[15:0];
                  $display("[APB_SLAVE_REG][DC] LENGTH_REG_ADDR programmed = %0d", pwdata[15:0]);
              end

              `DC_CTRL_REG_ADDR: begin
                  dc_start_reg <= pwdata[`DC_CTRL_START_BIT];
                  if (pwdata[`DC_CTRL_START_BIT])
                      $display("[APB_SLAVE_REG][DC] START command generated");
              end

              `DC_IRQ_CLEAR_REG_ADDR: begin
                  dc_irq_clear_reg <= pwdata[`DC_IRQ_CLEAR_BIT];
                  if (pwdata[`DC_IRQ_CLEAR_BIT])
                      $display("[APB_SLAVE_REG][DC] IRQ_CLEAR command generated");
              end

              // Data Processor Registers
              `DP_SRC_REG_ADDR: begin
                  dp_src_addr_reg <= pwdata[7:0];
                  $display("[APB_SLAVE_REG][DP] SRC_REG_ADDR programmed = %0d", pwdata[7:0]);
              end

	      `DP_DST_REG_ADDR: begin
                dp_dst_addr_reg <= pwdata[7:0];
                $display("[APB_SLAVE_REG][DP] DST programmed = %0d", pwdata[7:0]);
              end

              `DP_LENGTH_REG_ADDR: begin
                  dp_length_reg <= pwdata[15:0];
                  $display("[APB_SLAVE_REG][DP] LENGTH programmed = %0d", pwdata[15:0]);
              end

              `DP_CTRL_REG_ADDR: begin
                  dp_start_reg <= pwdata[`DP_CTRL_START_BIT];
                  if (pwdata[`DP_CTRL_START_BIT])
                      $display("[APB_SLAVE_REG][DP] START command generated");
              end

              `DP_IRQ_CLEAR_REG_ADDR: begin
                  dp_irq_clear_reg <= pwdata[`DP_IRQ_CLEAR_BIT];
                  if (pwdata[`DP_IRQ_CLEAR_BIT])
                      $display("[APB_SLAVE_REG][DP] IRQ_CLEAR command generated");
              end

              //================================================
              // Data Calculator
              //================================================

              `CALC_CFG_REG_ADDR: begin
                calc_op_sel_reg <= pwdata[`CALC_CFG_OP_SEL_BIT];

                if (pwdata[`CALC_CFG_OP_SEL_BIT] == `CALC_OP_ADD)
                  $display("[APB_SLAVE_REG][CALC] OP_SEL programmed = ADD");
                else
                  $display("[APB_SLAVE_REG][CALC] OP_SEL programmed = SUB");
              end

              `CALC_CTRL_REG_ADDR: begin
                calc_start_reg <= pwdata[`CALC_CTRL_START_BIT];

                if (pwdata[`CALC_CTRL_START_BIT])
                  $display("[APB_SLAVE_REG][CALC] START command generated");
              end

              `CALC_IRQ_CLEAR_REG_ADDR: begin
                calc_irq_clear_reg <= pwdata[`CALC_IRQ_CLEAR_BIT];

                if (pwdata[`CALC_IRQ_CLEAR_BIT])
                  $display("[APB_SLAVE_REG][CALC] IRQ_CLEAR command generated");
              end

              default:
                  $display("[APB_SLAVE_REG][WARNING] Write to unmapped address 0x%04h", paddr);

           endcase

        end

      end  // }

    end  //}

    //========================================================
    // APB Registers READ Logic
    //========================================================

    always_comb begin

      prdata = 32'h0000_0000;

      if (psel && !pwrite) begin

        case (paddr)

          // Data Controller Registers
          `DC_SRC_REG_ADDR        : prdata[7:0]                    = dc_src_addr_reg;
          `DC_DST_REG_ADDR        : prdata[7:0]                    = dc_dst_addr_reg;
          `DC_LENGTH_REG_ADDR     : prdata[15:0]                   = dc_length_reg;
          `DC_CTRL_REG_ADDR       : prdata[`DC_CTRL_START_BIT]     = dc_start_reg;
          `DC_STATUS_REG_ADDR     : begin
                                      prdata[`DC_STATUS_BUSY_BIT]  = dc_busy;
                                      prdata[`DC_STATUS_DONE_BIT]  = dc_done;
                                      prdata[`DC_STATUS_ERROR_BIT] = dc_error;
                                    end
          `DC_IRQ_STATUS_REG_ADDR : prdata[`DC_IRQ_STATUS_BIT]     = dc_irq_status;

          // Data Processor Registers
          `DP_SRC_REG_ADDR        : prdata[7:0]                    = dp_src_addr_reg;
          `DP_LENGTH_REG_ADDR     : prdata[15:0]                   = dp_length_reg;
          `DP_CTRL_REG_ADDR       : prdata[`DP_CTRL_START_BIT]     = dp_start_reg;
          `DP_STATUS_REG_ADDR     : begin
                                      prdata[`DP_STATUS_BUSY_BIT]  = dp_busy;
                                      prdata[`DP_STATUS_DONE_BIT]  = dp_done;
                                      prdata[`DP_STATUS_ERROR_BIT] = dp_error;
                                    end
          `DP_IRQ_STATUS_REG_ADDR : prdata[`DP_IRQ_STATUS_BIT]     = dp_irq_status;

          //==================================================
          // Data Calculator
          //==================================================

          `CALC_CFG_REG_ADDR:
            prdata[`CALC_CFG_OP_SEL_BIT] = calc_op_sel_reg;

          `CALC_CTRL_REG_ADDR:
            prdata[`CALC_CTRL_START_BIT] = calc_start_reg;

          `CALC_STATUS_REG_ADDR: begin
            prdata[`CALC_STATUS_BUSY_BIT]  = calc_busy;
            prdata[`CALC_STATUS_DONE_BIT]  = calc_done;
            prdata[`CALC_STATUS_ERROR_BIT] = calc_error;
          end

          `CALC_RESULT_REG_ADDR:
            prdata = calc_result;

          `CALC_IRQ_STATUS_REG_ADDR:
            prdata[`CALC_IRQ_STATUS_BIT] = calc_irq_status;

          default : prdata = 32'h0000_0000;

        endcase

      end

    end

    //========================================================
    // APB READ Debug Prints
    //========================================================

    always_ff @(posedge pclk) begin

        if (preset_n && psel && penable && !pwrite && pready) begin

            case (paddr)

                // Data Controller
                `DC_SRC_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] SRC_ADDR = %0d", prdata[7:0]);

                `DC_DST_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] DST_ADDR = %0d", prdata[7:0]);

                `DC_LENGTH_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] LENGTH = %0d", prdata[15:0]);

                `DC_CTRL_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] START = %0b", prdata[`DC_CTRL_START_BIT]);

                `DC_STATUS_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] STATUS BUSY=%0b DONE=%0b ERROR=%0b",
                             prdata[`DC_STATUS_BUSY_BIT],
                             prdata[`DC_STATUS_DONE_BIT],
                             prdata[`DC_STATUS_ERROR_BIT]);

                `DC_IRQ_STATUS_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DC] IRQ_STATUS = %0b", prdata[`DC_IRQ_STATUS_BIT]);

                // Data Processor
                `DP_SRC_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DP] SRC_ADDR = %0d", prdata[7:0]);

                `DP_LENGTH_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DP] LENGTH = %0d", prdata[15:0]);

                `DP_CTRL_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DP] START = %0b", prdata[`DP_CTRL_START_BIT]);

                `DP_STATUS_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DP] STATUS BUSY=%0b DONE=%0b ERROR=%0b",
                             prdata[`DP_STATUS_BUSY_BIT],
                             prdata[`DP_STATUS_DONE_BIT],
                             prdata[`DP_STATUS_ERROR_BIT]);

                `DP_IRQ_STATUS_REG_ADDR:
                    $display("[APB_SLAVE_REG][READ][DP] IRQ_STATUS = %0b", prdata[`DP_IRQ_STATUS_BIT]);

                // Calculator
                `CALC_CFG_REG_ADDR:
                  $display("[APB_SLAVE_REG][READ][CALC] OP_SEL = %0b", prdata[`CALC_CFG_OP_SEL_BIT]);

                `CALC_STATUS_REG_ADDR:
                  $display("[APB_SLAVE_REG][READ][CALC] STATUS BUSY=%0b DONE=%0b ERROR=%0b",
                           prdata[`CALC_STATUS_BUSY_BIT],
                           prdata[`CALC_STATUS_DONE_BIT],
                           prdata[`CALC_STATUS_ERROR_BIT]);

                `CALC_RESULT_REG_ADDR:
                  $display("[APB_SLAVE_REG][READ][CALC] RESULT = 0x%08h", prdata);

                `CALC_IRQ_STATUS_REG_ADDR:
                  $display("[APB_SLAVE_REG][READ][CALC] IRQ_STATUS = %0b", prdata[`CALC_IRQ_STATUS_BIT]);

                default:
                  $display("[APB_SLAVE_REG][READ][WARNING] Unmapped address 0x%04h", paddr);

            endcase

        end

    end

endmodule
