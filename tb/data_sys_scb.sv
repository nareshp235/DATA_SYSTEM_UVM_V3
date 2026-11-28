//============================================================
// File Name   : dpu_scoreboard.sv
// Description : Scoreboard / reference model for DPU V2
//
// Purpose:
// - Observes DPU and Processor programming through APB monitor
// - Tracks expected configuration and operation state
// - Models DPU SRAM copy behavior
// - Models Data Processor accumulation result
// - Checks DPU destination SRAM on DPU IRQ
// - Checks PROC_RESULT when software reads it
// - Handles valid/error configurations
// - Ignores duplicate START while block is active/not cleared
// - Flushes outstanding expected state on reset
//
// Notes:
// - Scoreboard is not only a comparator; it maintains an
//   independent expected-state/reference model
// - Uses HDL backdoor access only for SRAM reference/checking
//============================================================

`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_dc_irq)
`uvm_analysis_imp_decl(_dp_irq)

class data_sys_scb extends uvm_scoreboard;

    `uvm_component_utils(data_sys_scb)

    virtual apb_if vif;

    uvm_analysis_imp_apb    #(apb_txn, data_sys_scb) apb_imp;
    uvm_analysis_imp_dc_irq #(bit, data_sys_scb)     dc_irq_imp;
    uvm_analysis_imp_dp_irq #(bit, data_sys_scb)     dp_irq_imp;

    //========================================================
    // DC Expected Configuration / State
    //========================================================
    bit [7:0]  dc_src_addr;
    bit [7:0]  dc_dst_addr;
    bit [15:0] dc_length;

    bit dc_active;
    bit dc_irq_pending;
    bit dc_expected_error;

    //========================================================
    // DP Expected Configuration / State
    //========================================================
    bit [7:0]  dp_src_addr;
    bit [15:0] dp_length;

    bit dp_active;
    bit dp_irq_pending;
    bit dp_expected_error;

    bit [31:0] expected_dp_result;

    //========================================================
    // Reference SRAM
    //========================================================
    bit [31:0] ref_mem [0:`SRAM_DEPTH-1];
    bit        ref_mem_valid;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_system_scoreboard", uvm_component parent = null);

      super.new(name, parent);

      apb_imp    = new("apb_imp", this);
      dc_irq_imp = new("dc_irq_imp", this);
      dp_irq_imp = new("dp_irq_imp", this);

    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);

      super.build_phase(phase);

      if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
          `uvm_fatal("DATA_SYS_SCB", "Unable to get virtual APB interface")

      reset_model();

    endfunction

    //========================================================
    // Reset Monitor
    //========================================================
    task run_phase(uvm_phase phase);
      forever begin
        @(negedge vif.preset_n);
        reset_model();
        `uvm_info("DATA_SYS_SCB", "Reset observed - outstanding expected state flushed", UVM_LOW)
      end
    endtask

    //========================================================
    // Reset Reference State
    //========================================================
    function void reset_model();

      dc_src_addr       = '0;
      dc_dst_addr       = '0;
      dc_length         = '0;
      dc_active         = 1'b0;
      dc_irq_pending    = 1'b0;
      dc_expected_error = 1'b0;

      dp_src_addr       = '0;
      dp_length         = '0;
      dp_active         = 1'b0;
      dp_irq_pending    = 1'b0;
      dp_expected_error = 1'b0;

      expected_dp_result = '0;
      ref_mem_valid        = 1'b0;

    endfunction

    //========================================================
    // SRAM Snapshot
    //========================================================
    function void snapshot_sram();

      uvm_hdl_data_t data;
      string path;

      for (int i = 0; i < `SRAM_DEPTH; i++) begin
          path = $sformatf("data_sys_tb_top.dut.u_sram_model.mem[%0d]", i);

          if (!uvm_hdl_read(path, data))
              `uvm_fatal("DATA_SYS_SCB", $sformatf("Unable to read SRAM location %s", path))

          ref_mem[i] = data[31:0];
      end

      ref_mem_valid = 1'b1;
      `uvm_info("DATA_SYS_SCB", "SRAM snapshot captured", UVM_MEDIUM)

    endfunction

    //========================================================
    // Build Expected DC Transfer
    //========================================================
    function void build_expected_dc();

      dc_expected_error = (dc_length == 0) || ((int'(dc_src_addr) + int'(dc_length)) > `SRAM_DEPTH) || ((int'(dc_dst_addr) + int'(dc_length)) > `SRAM_DEPTH);

      if (dc_expected_error) begin
        `uvm_info("DATA_SYS_SCB", $sformatf("DPU invalid configuration expected: SRC=%0d DST=%0d LENGTH=%0d", dc_src_addr, dc_dst_addr, dc_length), UVM_LOW)
        return;
      end

      snapshot_sram();

      // Sequential modelling preserves forward-overlap behavior.
      for (int i = 0; i < dc_length; i++)
        ref_mem[dc_dst_addr + i] = ref_mem[dc_src_addr + i];

      `uvm_info("DATA_SYS_SCB", $sformatf("Expected DC transfer built: SRC=%0d DST=%0d LENGTH=%0d", dc_src_addr, dc_dst_addr, dc_length), UVM_LOW)

    endfunction

    //========================================================
    // Build Expected Data Processor Result
    //========================================================
    function void build_expected_dp();

      bit [31:0] sum;

      dp_expected_error = (dp_length == 0) || ((int'(dp_src_addr) + int'(dp_length)) > `SRAM_DEPTH);

      if (dp_expected_error) begin
        `uvm_info("DATA_SYS_SCB", $sformatf("Processor invalid configuration expected: SRC=%0d LENGTH=%0d", dp_src_addr, dp_length), UVM_LOW)
        return;
      end

      // Processor may also be tested independently of DC.
      if (!ref_mem_valid)
        snapshot_sram();

      sum = '0;

      for (int i = 0; i < dp_length; i++)
        sum = sum + ref_mem[dp_src_addr + i];

      expected_dp_result = sum;

      `uvm_info("DATA_SYS_SCB", $sformatf("Expected Processor result built: SRC=%0d LENGTH=%0d RESULT=0x%08h", dp_src_addr, dp_length, expected_dp_result), UVM_LOW)

    endfunction

    //========================================================
    // Check DC Destination SRAM
    //========================================================
    function void check_dc_destination();

      uvm_hdl_data_t actual;
      string path;

      `uvm_info("DATA_SYS_SCB", "Checking DC destination SRAM...", UVM_LOW)

      for (int i = 0; i < dc_length; i++) begin

          path = $sformatf("data_sys_tb_top.dut.u_sram_model.mem[%0d]", dc_dst_addr + i);

          if (!uvm_hdl_read(path, actual))
              `uvm_fatal("DATA_SYS_SCB", $sformatf("Unable to read %s", path))

          if (actual[31:0] !== ref_mem[dc_dst_addr + i])
              `uvm_error("DATA_SYS_SCB", $sformatf("DPU mismatch DST[%0d]: actual=0x%08h expected=0x%08h", dc_dst_addr+i, actual[31:0], ref_mem[dc_dst_addr+i]))
          else
              `uvm_info("DATA_SYS_SCB", $sformatf("PASS: DPU DST[%0d] = 0x%08h", dc_dst_addr+i, actual[31:0]), UVM_MEDIUM)

      end

    endfunction

    //========================================================
    // APB Transaction Input
    //========================================================
    function void write_apb(apb_txn t);

      // ---------------------------------------------------
      // APB READS
      // ---------------------------------------------------
      if (!t.write) begin

        // Check processor result through SW-visible register.
        if (t.addr == `DP_RESULT_REG_ADDR && !dp_expected_error) begin

          if (t.rdata !== expected_dp_result)
            `uvm_error("DATA_SYS_SCB", $sformatf("DP_RESULT mismatch: actual=0x%08h expected=0x%08h", t.rdata, expected_dp_result))
          else
            `uvm_info("DATA_SYS_SCB", $sformatf("PASS: DP_RESULT = 0x%08h", t.rdata), UVM_LOW)

        end

        return;
      end

      // ---------------------------------------------------
      // APB WRITES
      // ---------------------------------------------------
      case (t.addr)

        //================================================
        // DC Registers
        //================================================
        `DC_SRC_REG_ADDR: begin
          dc_src_addr = t.data[7:0];
          `uvm_info("DATA_SYS_SCB", $sformatf("Observed DC SRC_REG_ADDR = %0d", dc_src_addr), UVM_MEDIUM)
        end

        `DC_DST_REG_ADDR: begin
          dc_dst_addr = t.data[7:0];
          `uvm_info("DATA_SYS_SCB", $sformatf("Observed DC DST_REG_ADDR = %0d", dc_dst_addr), UVM_MEDIUM)
        end

        `DC_LENGTH_REG_ADDR: begin
          dc_length = t.data[15:0];
          `uvm_info("DATA_SYS_SCB", $sformatf("Observed DC LENGTH_REG_ADDR = %0d", dc_length), UVM_MEDIUM)
        end

        `DC_CTRL_REG_ADDR: begin
          if (t.data[`DC_CTRL_START_BIT]) begin

            if (dc_active || dc_irq_pending) begin
                `uvm_info("DATA_SYS_SCB", "DPU START observed while active/IRQ pending - ignored by reference model", UVM_LOW)
            end
            else begin
              dc_active = 1'b1;
              `uvm_info("DATA_SYS_SCB", $sformatf("DPU START: SRC=%0d DST=%0d LENGTH=%0d", dc_src_addr, dc_dst_addr, dc_length), UVM_LOW)
              build_expected_dc();
            end
          end
        end

        `DC_IRQ_CLEAR_REG_ADDR: begin
          if (t.data[`DC_IRQ_CLEAR_BIT]) begin
            dc_irq_pending = 1'b0;
            `uvm_info("DATA_SYS_SCB", "DPU IRQ_CLEAR observed", UVM_MEDIUM)
          end
        end

        //================================================
        // DP Registers
        //================================================
        `DP_SRC_REG_ADDR: begin
          dp_src_addr = t.data[7:0];
          `uvm_info("DATA_SYS_SCB", $sformatf("Observed DP SRC_REG_ADDR = %0d", dp_src_addr), UVM_MEDIUM)
        end

        `DP_LENGTH_REG_ADDR: begin
          dp_length = t.data[15:0];
          `uvm_info("DATA_SYS_SCB", $sformatf("Observed DP LENGTH = %0d", dp_length), UVM_MEDIUM)
        end

        `DP_CTRL_REG_ADDR: begin
          if (t.data[`DP_CTRL_START_BIT]) begin

            if (dp_active || dp_irq_pending) begin
                `uvm_info("DATA_SYS_SCB", "PROC START observed while active/IRQ pending - ignored by reference model", UVM_LOW)
            end
            else begin
              dp_active = 1'b1;
              `uvm_info("DATA_SYS_SCB", $sformatf("DP START: SRC=%0d LENGTH=%0d", dp_src_addr, dp_length), UVM_LOW)
              build_expected_dp();
            end
          end
        end

        `DP_IRQ_CLEAR_REG_ADDR: begin
          if (t.data[`DP_IRQ_CLEAR_BIT]) begin
            dp_irq_pending = 1'b0;
            `uvm_info("DATA_SYS_SCB", "DP IRQ_CLEAR observed", UVM_MEDIUM)
          end
        end

        default: begin
        end

      endcase

    endfunction

    //========================================================
    // DC IRQ Input
    //========================================================
    function void write_dc_irq(bit irq_value);

      if (!irq_value)
        return;

      `uvm_info("DATA_SYS_SCB", "DPU IRQ assertion observed", UVM_LOW)

      dc_active      = 1'b0;
      dc_irq_pending = 1'b1;

      if (dc_expected_error)
        `uvm_info("DATA_SYS_SCB", "DPU IRQ received for expected invalid configuration", UVM_LOW)
      else
        check_dc_destination();

    endfunction

    //========================================================
    // DP IRQ Input
    //========================================================
    function void write_dp_irq(bit irq_value);

      if (!irq_value)
        return;

      `uvm_info("DATA_SYS_SCB", "Processor IRQ assertion observed", UVM_LOW)

      dp_active      = 1'b0;
      dp_irq_pending = 1'b1;

      if (dp_expected_error)
        `uvm_info("DATA_SYS_SCB", "Processor IRQ received for expected invalid configuration", UVM_LOW)
      else
        `uvm_info("DATA_SYS_SCB", $sformatf("Processor completed - expected RESULT=0x%08h", expected_dp_result), UVM_LOW)

    endfunction

endclass
