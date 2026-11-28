//============================================================
// File Name   : data_system_top.sv
// Description : Top-level DUT for Data System V3
//
// V3 Architecture:
// - Data Controller moves data within SRAM0
// - Data Processor reads SRAM0 and writes SRAM1
// - Data Calculator operates on SRAM1 data
//
// Data Flow:
//   DC  : SRAM0 SRC -> SRAM0 DST
//   DP  : SRAM0 SRC -> SRAM1 DST
//   CALC: SRAM1 data -> ADD/SUB -> RESULT
//============================================================

module data_sys_top (

    input  logic         pclk,
    input  logic         preset_n,

    //========================================================
    // DUT APB Interface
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
    // Interrupt Outputs
    //========================================================
    output logic         dc_irq,
    output logic         dp_irq,
    output logic         calc_irq

);

    //========================================================
    // DC Configuration / Control & Status
    //========================================================
    logic [7:0]   dc_src_addr;
    logic [7:0]   dc_dst_addr;
    logic [15:0]  dc_length;
    logic         dc_start;
    logic         dc_irq_clear;

    logic dc_busy;
    logic dc_done;
    logic dc_error;

    //========================================================
    // DP Configuration / Control & Status
    //========================================================
    logic [7:0]   dp_src_addr;
    logic [7:0]  dp_dst_addr;
    logic [15:0]  dp_length;
    logic         dp_start;
    logic         dp_irq_clear;

    logic         dp_busy;
    logic         dp_done;
    logic         dp_error;

     //========================================================
    // Calculator Configuration / Status
    //========================================================
    logic        calc_op_sel;
    logic        calc_start;
    logic        calc_irq_clear;

    logic        calc_busy;
    logic        calc_done;
    logic        calc_error;
    logic [31:0] calc_result;

    //========================================================
    // DC <-> SRAM0 Interface
    //========================================================
    logic         dc_sram_we;
    logic [7:0]   dc_sram_waddr;
    logic [31:0]  dc_sram_wdata;
    logic [7:0]   dc_sram_raddr;
    logic [31:0]  dc_sram_rdata;

    //========================================================
    // DP SRAM0 READ Interface
    //========================================================
    logic [7:0]   dp_sram0_raddr;
    logic [31:0]  dp_sram0_rdata;

    //========================================================
    // DP SRAM1 Write Interface
    //========================================================
    logic        dp_sram1_we;
    logic [7:0]  dp_sram1_waddr;
    logic [31:0] dp_sram1_wdata;

    //========================================================
    // Shared SRAM0 Interface
    //========================================================
    logic         sram0_we;
    logic [7:0]   sram0_waddr;
    logic [31:0]  sram0_wdata;

    logic [7:0]   sram0_raddr;
    logic [31:0]  sram0_rdata;

    //========================================================
    // SRAM1 Calculator Operand Read Taps
    //
    // Calculator currently operates on four words starting
    // from addresses 0,1,2,3.
    //========================================================
    logic [31:0] calc_data0;
    logic [31:0] calc_data1;
    logic [31:0] calc_data2;
    logic [31:0] calc_data3;

    //========================================================
    // APB Register Block
    //========================================================
    apb_slave_reg u_apb_slave_reg (

        .pclk              (pclk),
        .preset_n          (preset_n),

        .psel              (psel),
        .penable           (penable),
        .pwrite            (pwrite),
        .paddr             (paddr),
        .pwdata            (pwdata),

        .prdata            (prdata),
        .pready            (pready),
        .pslverr           (pslverr),

        // DC Interface
        .dc_src_addr      (dc_src_addr),
        .dc_dst_addr      (dc_dst_addr),
        .dc_length        (dc_length),
        .dc_start         (dc_start),
        .dc_irq_clear     (dc_irq_clear),

        .dc_busy          (dc_busy),
        .dc_done          (dc_done),
        .dc_error         (dc_error),
        .dc_irq_status    (dc_irq),

        // DP Interface
        .dp_src_addr     (dp_src_addr),
	.dp_dst_addr     (dp_dst_addr),
        .dp_length       (dp_length),
        .dp_start        (dp_start),
        .dp_irq_clear    (dp_irq_clear),

        .dp_busy         (dp_busy),
        .dp_done         (dp_done),
        .dp_error        (dp_error),
        .dp_irq_status   (dp_irq),

	// Calculator Interface
        .calc_op_sel         (calc_op_sel),
        .calc_start          (calc_start),
        .calc_irq_clear      (calc_irq_clear),

        .calc_busy           (calc_busy),
        .calc_done           (calc_done),
        .calc_error          (calc_error),
        .calc_result         (calc_result),
        .calc_irq_status     (calc_irq)

    );

    //========================================================
    // Data Controller = Moves data within SRAM0
    //========================================================
    data_controller u_data_controller (

        .clk            (pclk),
        .rst_n          (preset_n),

        .start          (dc_start),
        .src_addr       (dc_src_addr),
        .dst_addr       (dc_dst_addr),
        .length         (dc_length),
        .irq_clear      (dc_irq_clear),

        .sram_we        (dc_sram_we),
        .sram_waddr     (dc_sram_waddr),
        .sram_wdata     (dc_sram_wdata),

        .sram_raddr     (dc_sram_raddr),
        .sram_rdata     (dc_sram_rdata),

        .busy           (dc_busy),
        .done           (dc_done),
        .error          (dc_error),
        .irq            (dc_irq)

    );

    //========================================================
    // Data Processor = Reads SRAM0 and writes SRAM1
    //========================================================
    data_processor u_data_processor (

        .clk            (pclk),
        .rst_n          (preset_n),

        .start          (dp_start),
        .src_addr       (dp_src_addr),
	.dst_addr       (dp_dst_addr),
        .length         (dp_length),
        .irq_clear      (dp_irq_clear),

        .sram0_raddr     (dp_sram0_raddr),
        .sram0_rdata     (dp_sram0_rdata),

	.sram1_we     (dp_sram1_we),
        .sram1_waddr  (dp_sram1_waddr),
        .sram1_wdata  (dp_sram1_wdata),

        .busy           (dp_busy),
        .done           (dp_done),
        .error          (dp_error),
        .irq            (dp_irq)

    );

    //========================================================
    // Data Calculator
    //========================================================
    data_calculator u_data_calculator (

        .clk          (pclk),
        .rst_n        (preset_n),

        .op_sel       (calc_op_sel),
        .start        (calc_start),
        .irq_clear    (calc_irq_clear),

        .data0        (calc_data0),
        .data1        (calc_data1),
        .data2        (calc_data2),
        .data3        (calc_data3),

        .busy         (calc_busy),
        .done         (calc_done),
        .error        (calc_error),
        .result       (calc_result),
        .irq          (calc_irq)
    );

    //========================================================
    // SRAM0 Arbitration
    //
    // Priority:
    //   1. Data Controller
    //   2. Data Processor
    //
    // DC can read and write SRAM0.
    // DP only reads SRAM0.
    //========================================================

    always_comb begin

      // Safe defaults
      sram0_we    = 1'b0;
      sram0_waddr = '0;
      sram0_wdata = '0;
      sram0_raddr = '0;

      // DC owns SRAM0 while active
      if (dc_busy) begin
        sram0_we    = dc_sram_we;
        sram0_waddr = dc_sram_waddr;
        sram0_wdata = dc_sram_wdata;
        sram0_raddr = dc_sram_raddr;
      end

      // DP reads SRAM0 when DC is idle
      else if (dp_busy) begin
        sram0_we    = 1'b0;
        sram0_raddr = dp_sram0_raddr;
      end

    end

    //========================================================
    // SRAM0 read data broadcast
    //========================================================

    assign dc_sram_rdata  = sram0_rdata;
    assign dp_sram0_rdata = sram0_rdata;

    //========================================================
    // SRAM0 Model
    //========================================================
    sram_model u_sram0_model (

      .clk        (pclk),
      .rst_n      (preset_n),

      .we         (sram0_we),
      .waddr      (sram0_waddr),
      .wdata      (sram0_wdata),

      .raddr      (sram0_raddr),
      .rdata      (sram0_rdata),

      // Calculator taps unused for SRAM0
        .raddr1     ('0),
        .raddr2     ('0),
        .raddr3     ('0),

        .rdata1     (),
        .rdata2     (),
        .rdata3     ()

    );

    //========================================================
    // SRAM1
    //
    // DP writes SRAM1.
    // Calculator observes words [0:3].
    //========================================================
    sram_model u_sram1_model (

        .clk        (pclk),
        .rst_n      (preset_n),

        .we         (dp_sram1_we),
        .waddr      (dp_sram1_waddr),
        .wdata      (dp_sram1_wdata),

        .raddr      (8'd0),
        .rdata      (calc_data0),

        .raddr1     (8'd1),
        .rdata1     (calc_data1),

        .raddr2     (8'd2),
        .rdata2     (calc_data2),

        .raddr3     (8'd3),
        .rdata3     (calc_data3)
    );

endmodule
