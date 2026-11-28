//============================================================
// File Name   : data_controller.sv
// Description : Main Data controller FSM
//
// Function:
// - Accepts programmed SRC/DST/LENGTH values
// - Validates transfer configuration
// - Copies data between SRAM locations
// - Generates busy/done/error status
// - Raises IRQ on completion/error
//
// FSM:
// IDLE -> READ -> WRITE -> READ ...
//                     |
//                     +-> DONE
//
// Invalid configuration:
// IDLE -> ERROR
//============================================================

`include "common_types.svh"
// dut.vc have +incdir+common,
// so don't need: `include "../common/common_types.svh"

module data_controller (

    input  logic         clk,
    input  logic         rst_n,

    //--------------------------------------------------------
    // Control / Configuration Inputs
    //--------------------------------------------------------
    input  logic [7:0]   src_addr,
    input  logic [7:0]   dst_addr,
    input  logic [15:0]  length,

    input  logic         start,
    input  logic         irq_clear,

    //--------------------------------------------------------
    // SRAM Interface
    //--------------------------------------------------------
    output logic         sram_we,
    output logic [7:0]   sram_waddr,
    output logic [31:0]  sram_wdata,

    output logic [7:0]   sram_raddr,
    input  logic [31:0]  sram_rdata,

    //--------------------------------------------------------
    // Status Outputs
    //--------------------------------------------------------
    output logic         busy,
    output logic         done,
    output logic         error,
    output logic         irq

);

    //--------------------------------------------------------
    // DC FSM State
    //--------------------------------------------------------
    dc_state_t current_state, next_state;

    //--------------------------------------------------------
    // Internal Transfer State
    //--------------------------------------------------------
    logic [7:0]  src_ptr;
    logic [7:0]  dst_ptr;
    logic [15:0] transfer_count;

    logic [31:0] data_buffer;

    //--------------------------------------------------------
    // State-name helper for simulation/debug
    //--------------------------------------------------------
    function string state_name(dc_state_t state);
      case (state)
        DC_IDLE_STATE  : state_name = "DC_IDLE_STATE";
        DC_READ_STATE  : state_name = "DC_READ_STATE";
        DC_WRITE_STATE : state_name = "DC_WRITE_STATE";
        DC_DONE_STATE  : state_name = "DC_DONE_STATE";
        DC_ERROR_STATE : state_name = "DC_ERROR_STATE";
        default        : state_name = "UNKNOWN_STATE";
      endcase
    endfunction

    //--------------------------------------------------------
    // SRAM Read Address
    //
    // SRAM read is combinational, so continuously point the
    // read address at the current source pointer.
    //--------------------------------------------------------
    assign sram_raddr = src_ptr;

    //--------------------------------------------------------
    // FSM State Register
    //--------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin

      if (!rst_n) begin
        current_state <= DC_IDLE_STATE;
      end

      else begin
        if (current_state != next_state)
          $display("[DC][FSM] TIME=%0t %s -> %s", $time, state_name(current_state), state_name(next_state));
        current_state <= next_state;
      end

    end

    //--------------------------------------------------------
    // Next-State Logic
    //--------------------------------------------------------
    always_comb begin

      next_state = current_state;

      case (current_state)

        DC_IDLE_STATE: begin

          if (start) begin
	    $display("[DC] START Received @ SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length);
            if ((length == 0) || (({8'b0, src_addr} + length) > 16'd256) || (({8'b0, dst_addr} + length) > 16'd256)) begin
              next_state = DC_ERROR_STATE;
	      $display("[DC][ERROR] Invalid configuration: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length);
	    end
            else begin
	      $display("[DC] Valid configuration: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length);
              next_state = DC_READ_STATE;
	    end
          end

	  else begin
            next_state = DC_IDLE_STATE;
          end

        end

        DC_READ_STATE:
          next_state = DC_WRITE_STATE;

        DC_WRITE_STATE: begin
          if (transfer_count == (length - 1))
            next_state = DC_DONE_STATE;
          else
            next_state = DC_READ_STATE;
        end

        DC_DONE_STATE: begin
          if (irq_clear)
            next_state = DC_IDLE_STATE;
        end

        DC_ERROR_STATE: begin
          if (irq_clear)
            next_state = DC_IDLE_STATE;
        end

        default:
          next_state = DC_IDLE_STATE;

      endcase

    end

    //--------------------------------------------------------
    // Datapath / Output Logic
    //--------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin

      if (!rst_n) begin

        src_ptr        <= '0;
        dst_ptr        <= '0;
        transfer_count <= '0;
        data_buffer    <= '0;

        busy           <= 1'b0;
        done           <= 1'b0;
        error          <= 1'b0;
        irq            <= 1'b0;

        sram_we        <= 1'b0;
        sram_waddr     <= '0;
        sram_wdata     <= '0;

      end

      else begin

        // Default: SRAM write disabled unless WRITE state
        sram_we <= 1'b0;

        case (current_state)

          DC_IDLE_STATE: begin

            busy  <= 1'b0;
            done  <= 1'b0;
            error <= 1'b0;
            irq   <= 1'b0;

            if (start) begin

              src_ptr        <= src_addr;
              dst_ptr        <= dst_addr;
              transfer_count <= '0;

              busy <= 1'b1;

              $display("");
              $display("[DC] =====================================");
              $display("[DC] Starting DC DATA Transfer");
              $display("[DC] SRC_ADDR = %0d", src_addr);
              $display("[DC] DST_ADDR = %0d", dst_addr);
              $display("[DC] LENGTH   = %0d", length);
              $display("[DC] =====================================");
              $display("");

            end

          end

          DC_READ_STATE: begin
            data_buffer <= sram_rdata;
            $display("[DUT][READ ] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, src_ptr, sram_rdata);
          end

          DC_WRITE_STATE: begin

            sram_we    <= 1'b1;
            sram_waddr <= dst_ptr;
            sram_wdata <= data_buffer;

            $display("[DUT][WRITE] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, dst_ptr, data_buffer);

            src_ptr        <= src_ptr + 1'b1;
            dst_ptr        <= dst_ptr + 1'b1;
            transfer_count <= transfer_count + 1'b1;

          end

          DC_DONE_STATE: begin

            busy <= 1'b0;
            done <= 1'b1;
            irq  <= 1'b1;

            if (irq_clear) begin
              done <= 1'b0;
              irq  <= 1'b0;
            end

          end

          DC_ERROR_STATE: begin

            busy  <= 1'b0;
            error <= 1'b1;
            irq   <= 1'b1;

            if (irq_clear) begin
              error <= 1'b0;
              irq   <= 1'b0;
            end

          end

          default: begin
          end

        endcase

      end

    end

endmodule
