//============================================================
// File Name   : tb_trickbox.sv
// Description : Simulation-only APB register block for V3
//
// Purpose:
// - Configure TB simulation features
// - Select and trigger one-shot error injection
// - Enable/disable TB checkers
// - Report TB status and checker errors
//
// Note:
// - Not part of synthesizable DUT
// - Connected to independent TB APB interface
// - Error injection is armed by TRIGGER and consumed by
//   downstream TB fault-injection logic
//============================================================

module tb_trickbox (

    input  logic        pclk,
    input  logic        preset_n,

    //========================================================
    // TB APB Interface
    //========================================================
    input  logic        psel,
    input  logic        penable,
    input  logic        pwrite,
    input  logic [15:0] paddr,
    input  logic [31:0] pwdata,

    output logic [31:0] prdata,
    output logic        pready,
    output logic        pslverr,

    //========================================================
    // TB Control Outputs
    //========================================================
    output logic        tb_enable,
    output logic        error_inject_enable,
    output logic        simulation_mode,
    output logic        tb_event_trigger,

    //========================================================
    // Error Injection Control Outputs
    //========================================================
    output logic [4:0]  error_type,
    output logic [2:0]  error_target,
    output logic        error_trigger,

    //========================================================
    // Checker Control
    //========================================================
    output logic [5:0]  checker_enable,

    //========================================================
    // TB Status Inputs
    //========================================================
    input  logic        tb_model_active,
    input  logic        error_armed,
    input  logic        error_applied,
    input  logic        error_completed,

    input  logic [5:0]  checker_status,
    input  logic [31:0] checker_error_count

);

    //========================================================
    // TB Register Address Map
    //========================================================
    localparam logic [15:0] TB_CTRL_REG_ADDR          = 16'h0000;
    localparam logic [15:0] TB_STATUS_REG_ADDR        = 16'h0004;
    localparam logic [15:0] TB_ERROR_INJECT_REG_ADDR  = 16'h0008;
    localparam logic [15:0] TB_ERROR_TARGET_REG_ADDR  = 16'h000C;
    localparam logic [15:0] TB_ERROR_TRIGGER_REG_ADDR = 16'h0010;
    localparam logic [15:0] TB_CHECKER_CTRL_REG_ADDR  = 16'h0014;
    localparam logic [15:0] TB_CHECKER_STATUS_REG_ADDR= 16'h0018;
    localparam logic [15:0] TB_ERROR_COUNT_REG_ADDR   = 16'h001C;

    //========================================================
    // TB Register Storage
    //========================================================
    logic [31:0] tb_ctrl_reg;
    logic [31:0] tb_error_inject_reg;
    logic [31:0] tb_error_target_reg;
    logic [31:0] tb_checker_ctrl_reg;

    logic tb_error_trigger_reg;
    logic tb_event_trigger_reg;

    //========================================================
    // APB Response
    //========================================================
    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    //========================================================
    // Control Outputs
    //========================================================
    assign tb_enable           = tb_ctrl_reg[0];
    assign error_inject_enable = tb_ctrl_reg[1];
    assign simulation_mode     = tb_ctrl_reg[2];
    assign tb_event_trigger    = tb_event_trigger_reg;

    assign error_type          = tb_error_inject_reg[4:0];
    assign error_target        = tb_error_target_reg[2:0];
    assign error_trigger       = tb_error_trigger_reg;

    assign checker_enable      = tb_checker_ctrl_reg[5:0];

    //========================================================
    // APB Register Write Logic
    //========================================================
    always_ff @(posedge pclk or negedge preset_n) begin

      if (!preset_n) begin
        tb_ctrl_reg          <= '0;
        tb_error_inject_reg  <= '0;
        tb_error_target_reg  <= '0;
        tb_checker_ctrl_reg  <= 32'h0000_003F;

        tb_error_trigger_reg <= 1'b0;
        tb_event_trigger_reg <= 1'b0;
      end
      else begin

        // One-cycle command pulses
        tb_error_trigger_reg <= 1'b0;
        tb_event_trigger_reg <= 1'b0;

        if (psel && penable && pwrite && pready) begin

          $display("[TB_TRICKBOX][WRITE] TIME=%0t ADDR=0x%04h DATA=0x%08h", $time, paddr, pwdata);

          case (paddr)

            TB_CTRL_REG_ADDR: begin
              tb_ctrl_reg <= {28'h0, pwdata[2:0]};
              tb_event_trigger_reg <= pwdata[3];
              $display("[TB_TRICKBOX] CTRL: ENABLE=%0b INJECT_EN=%0b MODE=%0b EVENT=%0b",
                       pwdata[0], pwdata[1], pwdata[2], pwdata[3]);
            end

            TB_ERROR_INJECT_REG_ADDR: begin
              tb_error_inject_reg <= {27'h0, pwdata[4:0]};
              $display("[TB_TRICKBOX] ERROR_TYPE = 0x%02h", pwdata[4:0]);
            end

            TB_ERROR_TARGET_REG_ADDR: begin
              tb_error_target_reg <= {29'h0, pwdata[2:0]};
              $display("[TB_TRICKBOX] ERROR_TARGET = %0d", pwdata[2:0]);
            end

            TB_ERROR_TRIGGER_REG_ADDR: begin
              tb_error_trigger_reg <= pwdata[0];
              if (pwdata[0])
                $display("[TB_TRICKBOX] ERROR_TRIGGER command generated");
            end

            TB_CHECKER_CTRL_REG_ADDR: begin
              tb_checker_ctrl_reg <= {26'h0, pwdata[5:0]};
              $display("[TB_TRICKBOX] CHECKER_ENABLE = 0x%02h", pwdata[5:0]);
            end

            default:
              $display("[TB_TRICKBOX][WARNING] Unmapped or read-only register write ADDR=0x%04h", paddr);

          endcase
        end
      end
    end

    //========================================================
    // APB Register Read Logic
    //========================================================
    always_comb begin

      prdata = 32'h0000_0000;

      if (psel && !pwrite) begin

        case (paddr)

          TB_CTRL_REG_ADDR:
            prdata = tb_ctrl_reg;

          TB_STATUS_REG_ADDR: begin
            prdata[0] = tb_model_active;
            prdata[1] = error_armed;
            prdata[2] = error_applied;
            prdata[3] = error_completed;
          end

          TB_ERROR_INJECT_REG_ADDR:
            prdata = tb_error_inject_reg;

          TB_ERROR_TARGET_REG_ADDR:
            prdata = tb_error_target_reg;

          TB_CHECKER_CTRL_REG_ADDR:
            prdata = tb_checker_ctrl_reg;

          TB_CHECKER_STATUS_REG_ADDR:
            prdata[5:0] = checker_status;

          TB_ERROR_COUNT_REG_ADDR:
            prdata = checker_error_count;

          default:
            prdata = 32'h0000_0000;

        endcase
      end
    end

    //========================================================
    // APB Read Debug
    //========================================================
    always @(posedge pclk) begin
      if (preset_n && psel && penable && !pwrite && pready)
        $display("[TB_TRICKBOX][READ] TIME=%0t ADDR=0x%04h DATA=0x%08h", $time, paddr, prdata);
    end

endmodule
