# 8-bit ALU - SystemVerilog Design & Verification

A parameterized (default 8-bit) combinational ALU in SystemVerilog, verified in Xilinx Vivado with a self-checking
testbench, a UVM environment, SystemVerilog assertions (SVA) and functional coverage.

## Operations

| op | Name | Result | Flags |
|----|------|--------|-------|
| 0 | ADD | `a + b` | carry = carry-out, overflow = signed overflow |
| 1 | SUB | `a - b` | carry = borrow, overflow = signed overflow |
| 2-4 | AND / OR / XOR | bitwise | - |
| 5 | NOT | `~a` | - |
| 6-8 | SLL / SRL / SRA | `a` shifted by `b[2:0]` | - |
| 9-11 | EQ / LT / GT | 1-bit unsigned compare in bit 0 | - |
| 12-15 | unused | 0 | zero = 1 |

`zero` is set whenever `result == 0`. Carry and overflow are 0 for every operation except ADD and SUB.

## Verification summary (Vivado 2024.1, xsim)

| Item | Result |
|------|--------|
| Plain testbench: vectors checked against reference model | 1,053,589 (directed + exhaustive 16 ops × 65,536 pairs + random), 0 errors |
| UVM `alu_rand_test`: transactions compared by scoreboard | 3,588 (588 directed + 3,000 constrained-random), 0 errors |
| SVA assertions | 22, 0 failures (plain and UVM runs) |
| Functional coverage | 100 % (plain and UVM runs) |

Details, waveform, coverage report and UVM results: [`docs/results.md`](docs/results.md).

## Repository layout

```
rtl/
  alu_pkg.sv        opcodes + golden reference model (alu_ref)
  alu_rtl.sv        the ALU (DUT)
tb/
  alu_tb.sv         self-checking testbench: directed + exhaustive + random
  alu_sva.sv        assertion checker, bound into the DUT (simulation only)
  alu_cov.sv        functional coverage (covergroup), bound into the DUT (simulation only)
uvm/
  alu_if.sv         interface with clocking blocks
  alu_uvm_pkg.sv    transaction, sequences, driver, monitor, scoreboard, agent, env, tests
  alu_uvm_top.sv    UVM top (clock, interface, DUT, run_test)
docs/
  test_plan.md      verification plan: features, test cases, assertions, coverage, exit criteria
  results.md        simulation results, assertion summary, coverage report, waveform
  logs/             console output of the runs
  images/           waveform and coverage report screenshots
```

## How to run (Vivado)

1. Create an RTL project. Add `rtl/alu_pkg.sv` and `rtl/alu_rtl.sv` as **design sources**.
2. Add `tb/alu_tb.sv`, `tb/alu_sva.sv` and `tb/alu_cov.sv` as **simulation sources** (the last two are simulation only).
3. Set the simulation top to `alu_tb` and the runtime to run until the end:
   ```tcl
   set_property top alu_tb [get_filesets sim_1]
   set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]
   ```
4. Run Behavioral Simulation. Expect `errors=0`, `TEST PASSED`, the assertion summary and `functional coverage = 100.00 %`.
5. Coverage report (with the simulation still open):
   ```tcl
   write_xsim_coverage
   export_xsim_coverage -output_dir cov_report -open_html true
   ```

### UVM run

1. Add `uvm/alu_if.sv`, `uvm/alu_uvm_pkg.sv` and `uvm/alu_uvm_top.sv` as **simulation sources** (keep `alu_sva.sv` and `alu_cov.sv`).
2. Enable the UVM library and select the UVM top:
   ```tcl
   set_property top alu_uvm_top [get_filesets sim_1]
   set_property -name {xsim.compile.xvlog.more_options} -value {-L uvm} -objects [get_filesets sim_1]
   set_property -name {xsim.elaborate.xelab.more_options} -value {-L uvm} -objects [get_filesets sim_1]
   set_property -name {xsim.simulate.runtime} -value {-all} -objects [get_filesets sim_1]
   ```
3. Run Behavioral Simulation. The default test is `alu_rand_test` (directed sequence, then 3,000 constrained-random items).
   To run the directed-only test:
   ```tcl
   set_property -name {xsim.simulate.xsim.more_options} -value {-testplusarg UVM_TESTNAME=alu_directed_test} -objects [get_filesets sim_1]
   ```

## Roadmap

- [x] Self-checking testbench, SVA and functional coverage
- [x] UVM environment with scoreboard, directed and constrained-random sequences (`alu_rand_test` passing)
- [ ] Standalone run of `alu_directed_test`
