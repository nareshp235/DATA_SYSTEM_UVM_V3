# VCS Simulation Flow

## 1. Single Test / Debug

Run:

    ./sim/compile_sim_vcs.sh <test_name>

With waveform:

    ./sim/compile_sim_vcs.sh <test_name> +WAVES

Flow:

    Compile
      ↓
    Run one UVM test
      ↓
    PASS / FAIL
      ↓
    Coverage
      ↓
    Optional FSDB → Verdi

Use this while developing and debugging individual tests.

---

## 2. Regression

Run:

    ./sim/regression_vcs.sh

Flow:

    Compile ONCE
        ↓
    Run ALL tests
        ↓
    PASS / FAIL summary
        ↓
    Cumulative coverage
        ↓
    URG coverage report

No FSDB is generated during regression.

---

## Verification Flow

    Develop Test
        ↓
    Run + Debug
        ↓
    Test PASS
        ↓
    Add to Regression
        ↓
    Run Regression
        ↓
    Check Coverage
        ↓
    Identify Coverage Holes
        ↓
    Add / Improve Tests
        ↓
    Coverage Closure

## Easy Rule

    compile_sim_vcs.sh = ONE TEST + DEBUG

    regression_vcs.sh  = ALL TESTS + COVERAGE

## SIMPLE THUMB RULE TO INCREASE COVERAGE

Coverage hole
    ↓
Identify missing scenario
    ↓
Create / improve test
    ↓
Include test in dpu_tb_pkg.sv
    ↓
Add test to regression_vcs.sh TESTS list
    ↓
Run regression
    ↓
Check merged coverage
    ↓
Repeat until coverage closure

So adding more tests alone isn't the goal. Add tests that specifically exercise uncovered bins, branches, FSM transitions, conditions, or crosses.
In short:
Find coverage hole → add targeted test → package it → add to regression → rerun → check coverage.
