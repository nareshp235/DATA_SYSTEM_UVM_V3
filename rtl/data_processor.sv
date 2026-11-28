//============================================================
// File Name   : data_processor.sv
// Description : Data Processor for Data System V3
//
// Function:
// - Reads LENGTH words from SRAM0 starting at SRC_ADDR
// - Writes those words into SRAM1 starting at DST_ADDR
// - Raises IRQ after completion/error
//
// V3 Role:
//   SRAM0[DP_SRC] -> Data Processor -> SRAM1[DP_DST]
//
// Error Conditions:
// - LENGTH == 0
// - SRC_ADDR + LENGTH > SRAM_DEPTH
// - DST_ADDR + LENGTH > SRAM_DEPTH
//============================================================

`include "common_defines.svh"
`include "common_types.svh"

module data_processor (

    input  logic         clk,
    input  logic         rst_n,

    //--------------------------------------------------------
    // Configuration / Control
    //--------------------------------------------------------
    input  logic         start,
    input  logic [7:0]   src_addr,
    input  logic [7:0]   dst_addr,
    input  logic [15:0]  length,
    input  logic         irq_clear,

    //--------------------------------------------------------
    // SRAM0 Read Interface
    //--------------------------------------------------------
    output logic [7:0]   sram0_raddr,
    input  logic [31:0]  sram0_rdata,

    //--------------------------------------------------------
    // SRAM1 Write Interface
    //--------------------------------------------------------
    output logic         sram1_we,
    output logic [7:0]   sram1_waddr,
    output logic [31:0]  sram1_wdata,

    //--------------------------------------------------------
    // Status
    //--------------------------------------------------------
    output logic         busy,
    output logic         done,
    output logic         error,
    output logic         irq

);

    dp_state_t current_state;
    dp_state_t next_state;

    logic [7:0]  src_ptr;
    logic [7:0]  dst_ptr;
    logic [15:0] transfer_count;
    logic [31:0] read_data_reg;

    //========================================================
    // State Name - Debug
    //========================================================
    function string state_name(dp_state_t state);
      case (state)
        DP_IDLE_STATE  : state_name = "DP_IDLE_STATE";
        DP_READ_STATE  : state_name = "DP_READ_STATE";
        DP_WRITE_STATE : state_name = "DP_WRITE_STATE";
        DP_DONE_STATE  : state_name = "DP_DONE_STATE";
        DP_ERROR_STATE : state_name = "DP_ERROR_STATE";
        default        : state_name = "UNKNOWN_STATE";
      endcase
    endfunction

    //========================================================
    // FSM State Register
    //========================================================
    always_ff @(posedge clk or negedge rst_n) begin
      if (!rst_n)
        current_state <= DP_IDLE_STATE;
      else begin
        if (current_state != next_state)
          $display("[DP][FSM] TIME=%0t %s -> %s", $time, state_name(current_state), state_name(next_state));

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
        DP_IDLE_STATE: begin

          if (start) begin
            if ((length == 0) ||
                (({8'b0, src_addr} + length) > `SRAM_DEPTH) ||
                (({8'b0, dst_addr} + length) > `SRAM_DEPTH)) begin

              next_state = DP_ERROR_STATE;

            end
            else begin
              next_state = DP_READ_STATE;
            end
          end
          else begin
            next_state = DP_IDLE_STATE;
          end

        end

        //----------------------------------------------------
        // READ SRAM0
        //----------------------------------------------------
        DP_READ_STATE: begin
          next_state = DP_WRITE_STATE;
        end

        //----------------------------------------------------
        // WRITE SRAM1
        //----------------------------------------------------
        DP_WRITE_STATE: begin

          if (transfer_count == (length - 1))
            next_state = DP_DONE_STATE;
          else
            next_state = DP_READ_STATE;

        end

        //----------------------------------------------------
        // DONE
        //----------------------------------------------------
        DP_DONE_STATE: begin

          if (irq_clear)
            next_state = DP_IDLE_STATE;
          else
            next_state = DP_DONE_STATE;

        end

        //----------------------------------------------------
        // ERROR
        //----------------------------------------------------
        DP_ERROR_STATE: begin

          if (irq_clear)
            next_state = DP_IDLE_STATE;
          else
            next_state = DP_ERROR_STATE;

        end

        default: next_state = DP_IDLE_STATE;

      endcase

    end

    //========================================================
    // Datapath / Transfer State
    //========================================================
    always_ff @(posedge clk or negedge rst_n) begin

      if (!rst_n) begin
        src_ptr        <= '0;
        dst_ptr        <= '0;
        transfer_count <= '0;
        read_data_reg  <= '0;
      end
      else begin

        case (current_state)

          //--------------------------------------------------
          // Capture new transfer configuration
          //--------------------------------------------------
          DP_IDLE_STATE: begin

            if (start) begin

              $display("[DP] START Received @ SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length);

              if ((length == 0) ||
                  (({8'b0, src_addr} + length) > `SRAM_DEPTH) ||
                  (({8'b0, dst_addr} + length) > `SRAM_DEPTH)) begin

                $display("[DP][ERROR] Invalid configuration: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length);

              end
              else begin

                src_ptr        <= src_addr;
                dst_ptr        <= dst_addr;
                transfer_count <= '0;

                $display("[DP] Valid configuration: SRAM0 SRC=%0d -> SRAM1 DST=%0d LENGTH=%0d", src_addr, dst_addr, length);

              end

            end

          end

          //--------------------------------------------------
          // Capture SRAM0 read data
          //--------------------------------------------------
          DP_READ_STATE: begin

            read_data_reg <= sram0_rdata;

            $display("[DP][SRAM0 READ] TIME=%0t ADDR=0x%0h DATA=0x%08h",
                     $time, src_ptr, sram0_rdata);

          end

          //--------------------------------------------------
          // SRAM1 write occurs through interface
          //--------------------------------------------------
          DP_WRITE_STATE: begin

            $display("[DP][SRAM1 WRITE] TIME=%0t ADDR=0x%0h DATA=0x%08h",
                     $time, dst_ptr, read_data_reg);

            src_ptr        <= src_ptr + 1'b1;
            dst_ptr        <= dst_ptr + 1'b1;
            transfer_count <= transfer_count + 1'b1;

          end

          DP_DONE_STATE: begin
            if (irq_clear)
              $display("[DP] IRQ_CLEAR received");
          end

          default: begin
          end

        endcase

      end

    end

    //========================================================
    // SRAM Interface / Status Outputs
    //========================================================
    always_comb begin

      // Safe defaults
      sram0_raddr = src_ptr;

      sram1_we    = 1'b0;
      sram1_waddr = dst_ptr;
      sram1_wdata = read_data_reg;

      busy  = 1'b0;
      done  = 1'b0;
      error = 1'b0;
      irq   = 1'b0;

      case (current_state)

        DP_READ_STATE: begin
          busy = 1'b1;
        end

        DP_WRITE_STATE: begin
          busy        = 1'b1;
          sram1_we    = 1'b1;
          sram1_waddr = dst_ptr;
          sram1_wdata = read_data_reg;
        end

        DP_DONE_STATE: begin
          done = 1'b1;
          irq  = 1'b1;
        end

        DP_ERROR_STATE: begin
          error = 1'b1;
          irq   = 1'b1;
        end

        default: begin
        end

      endcase

    end

endmodule
