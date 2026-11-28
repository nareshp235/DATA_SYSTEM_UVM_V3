
V3 should deliberately have two separate APB interfaces and two APB agents:
Agent 1 → DUT APB
Agent 2 → TB APB

That gives us a genuine multi-agent UVM environment and also lets us introduce TB simulation-only registers cleanly.
The architecture becomes:

                         data_sys_env
                             │
              ┌──────────────┴──────────────┐
              │                             │
              ▼                             ▼
         DUT APB Agent                 TB APB Agent
              │                             │
              ▼                             ▼
          dut_apb_if                    tb_apb_if
              │                             │
              ▼                             ▼
      +------------------+          +------------------+
      | data_system_top  |          |   tb_trickbox    |
      |                  |          |                  |
      | DC registers     |          | TB_CTRL_REG      |
      | DP registers     |          | TB_STATUS_REG    |
      | CALC registers   |          | error injection  |
      +------------------+          | TB modes/events  |
                                    +------------------+

So the responsibilities are clearly separated.
DUT APB agent programs real architectural registers:
DC registers
DP registers
CALC registers

These represent registers that conceptually exist in silicon.
TB APB agent programs verification-only registers:
TB_CTRL_REG
TB_STATUS_REG
TB_ERROR_INJECT_REG
TB_MODE_REG

These exist only in simulation.
For example, we can define the TB register block like:
TB register map

0x0000  TB_CTRL_REG
        bit[0] = enable TB feature
        bit[1] = inject calculator error
        bit[2] = select simulation mode
        bit[3] = trigger TB event

0x0004  TB_STATUS_REG
        bit[0] = TB model active
        bit[1] = error injection active
        bit[2] = calculator-agent status

Then the UVM architecture becomes:

data_sys_env
   │
   ├── dut_apb_agt
   │      ├── dut_apb_sqr
   │      ├── dut_apb_drv
   │      └── dut_apb_mon
   │
   ├── tb_apb_agt
   │      ├── tb_apb_sqr
   │      ├── tb_apb_drv
   │      └── tb_apb_mon
   │
   ├── virtual_sequencer
   │      ├── dut_apb_sqr handle
   │      └── tb_apb_sqr handle
   │
   ├── scoreboard
   └── coverage

Now we finally have a meaningful reason for a virtual sequence.
Example coordinated test:
Virtual Sequence
      │
      ├── TB APB:
      │     enable error injection
      │
      └── DUT APB:
            program calculator
            start calculator

or:
1. TB APB writes TB_CTRL_REG[1] = 1
        ↓
2. DUT APB programs CALC_CFG
        ↓
3. DUT APB writes CALC_START
        ↓
4. TB infrastructure injects calculator error
        ↓
5. Check CALC_ERROR + IRQ

This is a very good V3 learning architecture because it naturally introduces:
2 physical interfaces
2 agents
2 sequencers
2 drivers
2 monitors
virtual sequencer
virtual sequence
TB-only registers
architectural DUT registers
cross-agent coordination

So for V3, I recommend this split:
dut_apb_if
    → data_system_top
    → real HW registers

tb_apb_if
    → tb_trickbox
    → simulation-only registers

That is much cleaner than having two agents fight over one APB bus.

The key V3 changes are:
DP:
    added dp_dst_addr_reg

Calculator:
    calc_op_sel_reg       → stored configuration
    calc_start_reg        → one-cycle pulse
    calc_irq_clear_reg    → one-cycle pulse

HW → SW:
    calc_busy
    calc_done
    calc_error
    calc_result
    calc_irq_status

So the architectural programming flow becomes:
APB Agent
   ↓
apb_slave_reg
   ├── DC config/control
   ├── DP config/control
   └── CALC config/control

while status/result flows back in the opposite direction:
DC / DP / CALC hardware
          ↓
apb_slave_reg
          ↓
PRDATA
          ↓
software/UVM

For V3, data_system_top.sv now integrates:
APB register block
      |
      +--> Data Controller --> SRAM0
      |
      +--> Data Processor  --> SRAM0(read) --> SRAM1(write)
      |
      +--> Data Calculator --> SRAM1 operand data

One important architectural point: the second APB agent / TB simulation registers will not sit inside data_system_top. Those belong on the TB side in something like tb_trickbox, connected from data_sys_tb_top. data_system_top should contain only real DUT hardware.
For the Calculator, because our current data_calculator takes four operands simultaneously, this version assumes SRAM1 exposes four combinational calculator read taps.


The important V3 SRAM ownership is:
SRAM0
--------------------------------
Data Controller → READ + WRITE
Data Processor  → READ

Priority:
DC busy > DP busy


SRAM1
--------------------------------
Data Processor  → WRITE
Calculator      → READ operands

So the complete datapath is now very clear:
SRAM0[10:13]
      |
      | Data Controller
      v
SRAM0[20:23]
      |
      | Data Processor
      v
SRAM1[0:3]
      |
      | Data Calculator
      +-----------------------+
      |                       |
CFG[0]=0                  CFG[0]=1
      |                       |
data0 + data1            data2 - data3
      |                       |
      +----------+------------+
                 |
                 v
            CALC_RESULT

There is one intentional follow-up required: our existing sram_model.sv currently has only one combinational read port. This top assumes four read taps for SRAM1 (raddr, raddr1, raddr2, raddr3).


For V3, extend sram_model.sv to keep a single synchronous write port and provide four combinational read ports so the Calculator can observe four SRAM1 words at once.

For SRAM0, only the main read port is really used:
raddr/rdata → DC or DP

while:
raddr1/rdata1
raddr2/rdata2
raddr3/rdata3

can remain tied off.
For SRAM1:
DP writes:
waddr / wdata / we

Calculator reads:
raddr  = 0 → data0
raddr1 = 1 → data1
raddr2 = 2 → data2
raddr3 = 3 → data3

So Calculator sees:
SRAM1[0] ──► data0
SRAM1[1] ──► data1
SRAM1[2] ──► data2
SRAM1[3] ──► data3

One point: rst_n is currently unused in the SRAM itself. That is okay if we intentionally do not clear SRAM contents on reset, which is useful because tests can preload memory through backdoor access.

One thing to notice: with our current V3 specification, CALC_ERROR_STATE exists structurally, but there is no invalid calculator configuration yet because op_sel is a single bit and both 0 and 1 are legal:
op_sel = 0 → ADD
op_sel = 1 → SUB

So currently the normal flow is simply:
CALC_IDLE_STATE
      ↓ START
CALC_EXEC_STATE
      ↓
perform ADD or SUB
      ↓
CALC_DONE_STATE
      ↓ IRQ_CLEAR
CALC_IDLE_STATE

Later, TB-side error injection can give us a meaningful way to exercise CALC_ERROR_STATE.

For V3, adding a dedicated data_sys_config.sv UVM configuration class. This is a good enhancement because we now have two APB agents, TB-side registers, multiple checkers, and error-injection support.

The configuration class will control how the verification environment is constructed and configured, rather than controlling the DUT's architectural registers.

V3 TB configuration architecture:

                  data_sys_base_test
                          |
                          v
                   data_sys_config
                          |
                uvm_config_db::set()
                          |
                          v
                    data_sys_env
                          |
          +---------------+----------------+
          |               |                |
      DUT APB Agent   TB APB Agent     Checkers
          |               |                |
       ACTIVE           ACTIVE          ENABLED
          |               |                |
          +---------------+----------------+
                          |
                   Scoreboard
                   Coverage
                   Error Injection

tb/
├── config/
│   └── data_sys_config.sv
│
├── agents/
│   ├── dut_apb_agent/
│   └── tb_apb_agent/
│
├── trickbox/
│   └── tb_trickbox.sv
│
├── checkers/
├── sequences/
├── tests/
│   └── data_sys_base_test.sv
│
├── data_sys_env.sv
├── data_sys_scb.sv
├── data_sys_coverage.sv
├── data_sys_pkg.sv
└── data_sys_tb_top.sv
