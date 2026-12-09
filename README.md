# 8-bit ALU - SystemVerilog Design & Verification

A parameterized (default 8-bit) combinational ALU in SystemVerilog, verified in Xilinx Vivado with a self-checking
testbench, SystemVerilog assertions (SVA) and functional coverage. A UVM environment is planned (see Roadmap).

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
| Vectors checked against reference model | 1,053,589 (directed + exhaustive 16 ops × 65,536 pairs + random) |
| Testbench errors | 0 |
| SVA assertions | 22, 0 failures |
| Functional coverage | 100 % |

Details, waveform and coverage report: [`docs/results.md`](docs/results.md).

## Repository layout

```
rtl/
  alu_pkg.sv        opcodes + golden reference model (alu_ref)
  alu_rtl.sv        the ALU (DUT)
tb/
  alu_tb.sv         self-checking testbench: directed + exhaustive + random
  alu_sva.sv        assertion checker, bound into the DUT (simulation only)
  alu_cov.sv        functional coverage (covergroup), bound into the DUT (simulation only)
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

## Roadmap

- [ ] UVM environment (sequences, driver, monitor, scoreboard, agent, env, directed and random tests) in `uvm/`
