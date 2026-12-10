# ALU Verification Results

**Tool:** Xilinx Vivado 2024.1, xsim (behavioral simulation)
**Top modules:** `alu_tb` (plain self-checking testbench) and `alu_uvm_top` (UVM); `alu_sva.sv` and `alu_cov.sv` are bound into the DUT in both
**Test plan:** [`test_plan.md`](test_plan.md)

## 1. Summary

| Item | Result |
|------|--------|
| Test vectors checked | 1,053,589 (13 directed + 16 opcodes × 65,536 exhaustive + 5,000 random) |
| Testbench errors | **0** - `TEST PASSED` |
| Assertions | 22, **0 failures** (every assertion checked thousands of times, see section 3) |
| Functional coverage | **100.00 %** (all 8 coverpoints and 3 crosses fully covered) |
| Simulated time | 1,053,589 ns (about 14 s wall clock) |

## 2. Testbench output

Full console capture: [`logs/alu_console.log`](logs/alu_console.log)

```
[ALU_TB] checks=1053589 errors=0
[ALU_TB] ==> TEST PASSED
[ALU_COV] functional coverage = 100.00 %
[ALU_SVA] total assertion failures = 0
```

The testbench compares every result and flag (`result`, `carry`, `zero`, `overflow`) against an independent reference model
(`alu_ref` in `rtl/alu_pkg.sv`).

## 3. Assertion results

The assertion checker (`tb/alu_sva.sv`) is bound into the DUT. Each assertion is guarded by the condition under which it
applies, so the pass counts below are real checks.

| Assertion | Passes | Failures |
|-----------|-------:|---------:|
| `a_add` | 65,922 | 0 |
| `a_add_ovf` | 65,922 | 0 |
| `a_add_zero_operand` | 256 | 0 |
| `a_and` | 65,964 | 0 |
| `a_cmp_1bit` | 197,836 | 0 |
| `a_eq` | 65,952 | 0 |
| `a_flags_only_addsub` | 921,681 | 0 |
| `a_gt` | 65,913 | 0 |
| `a_lt` | 65,971 | 0 |
| `a_no_x` | 1,053,589 | 0 |
| `a_not` | 65,971 | 0 |
| `a_or` | 65,985 | 0 |
| `a_shift_zero` | 24,701 | 0 |
| `a_sll_lsb` | 57,769 | 0 |
| `a_sra_sign` | 65,901 | 0 |
| `a_srl_msb` | 57,688 | 0 |
| `a_sub` | 65,986 | 0 |
| `a_sub_equal` | 259 | 0 |
| `a_sub_ovf` | 65,986 | 0 |
| `a_unused_ops` | 262,144 | 0 |
| `a_xor_self` | 257 | 0 |
| `a_zero_flag` | 1,053,589 | 0 |

(Counts vary slightly between runs because part of the stimulus is random.)

## 4. Functional coverage

Generated in Vivado with:

```tcl
write_xsim_coverage
export_xsim_coverage -output_dir cov_report -open_html true
```

![ALU functional coverage report](images/alu_functional_coverage_report.jpg)

| Coverpoint / cross | Bins covered |
|--------------------|-------------:|
| `cp_op` (opcodes 0-11) | 12 / 12 |
| `cp_unused` (opcodes 12-15) | 4 / 4 |
| `cp_addsub` | 2 / 2 |
| `cp_a`, `cp_b` (operand classes) | 7 / 7 each |
| `cp_c`, `cp_z`, `cp_v` (flags) | 2 / 2 each |
| `x_op_zero` | 24 / 24 |
| `x_addsub_flags` | 8 / 8 |
| `x_op_a_corner` | 84 / 84 |
| **Total** | **38 / 38 variable bins, 116 / 116 cross bins = 100 %** |

## 5. Waveform - directed cases

![ALU waveform](images/alu_waveform_directed_cases.jpg)

First directed vectors, one per nanosecond (`errors` stays 0, `checks` counts up):

| Time (ns) | op | a | b | result | Flags | Test case |
|----------:|:--:|:-:|:-:|:------:|-------|-----------|
| 0-1 | ADD | ff | 01 | 00 | carry, zero | ALU-TC-01 |
| 1-2 | ADD | 7f | 01 | 80 | overflow | ALU-TC-02 |
| 2-3 | ADD | 80 | 80 | 00 | carry, zero, overflow | ALU-TC-03 |
| 3-4 | SUB | 00 | 01 | ff | carry (borrow) | ALU-TC-05 |
| 4-5 | SUB | 80 | 01 | 7f | overflow | ALU-TC-06 |
| 5-6 | SUB | 55 | 55 | 00 | zero | ALU-TC-07 |
| 6-7 | SRA | 80 | 02 | e0 | - | ALU-TC-12 |
| 7-8 | SRL | 80 | 02 | 20 | - | ALU-TC-11 |
| 8-9 | SLL | 01 | 07 | 80 | - | ALU-TC-10 |
| 9-10 | NOT | aa | 00 | 55 | - | ALU-TC-09 |
| 10+ | EQ | 12 | 12 | 01 | - | ALU-TC-15 |

## 6. Test case status

| Test cases | Method | Status |
|-----------|--------|--------|
| ALU-TC-01 to 22 (directed features, flags, unused opcodes, no X) | directed section + exhaustive sweep + assertions | PASS |
| ALU-TC-30 exhaustive sweep (16 ops × 65,536 pairs) | `alu_tb` | PASS |
| ALU-TC-31 random vectors (5,000) | `alu_tb` | PASS |
| ALU-TC-32 `alu_directed_test` as a standalone test | UVM environment | not run (its sequence is also executed inside `alu_rand_test`) |
| ALU-TC-33 `alu_rand_test` (directed sequence + 3,000 random items) | UVM environment | PASS (section 7) |

## 7. UVM results - `alu_rand_test`

Top: `alu_uvm_top`, UVM 1.2 (bundled with Vivado xsim). Console capture: [`logs/alu_uvm_rand_console.log`](logs/alu_uvm_rand_console.log)

| Item | Result |
|------|--------|
| Transactions compared by the scoreboard | 3,588 = 588 directed (12 ops × 7 corner values squared) + 3,000 constrained-random |
| Passed / failed | 3,588 / **0** |
| UVM report summary | `UVM_ERROR : 0`, `UVM_FATAL : 0` |
| Assertions (`alu_sva.sv`) | 22, **0 failures** (every assertion exercised, e.g. `a_add` 288, `a_sra_sign` 275, `a_unused_ops` 165 checks) |
| Functional coverage (`alu_cov.sv`) | **100.00 %** |
| Simulated time | 35,985 ns |

```
UVM_INFO alu_uvm_pkg.sv(176) @ 35985000: uvm_test_top.env.scb [SCB] compared=3588  passed=3588  failed=0
UVM_INFO alu_uvm_pkg.sv(178) @ 35985000: uvm_test_top.env.scb [SCB] *** ALU TEST PASSED ***
[ALU_COV] functional coverage = 100.00 %
[ALU_SVA] total assertion failures = 0
```

The random test also exercises the unused opcodes 12-15 (5 % of the random items), which the scoreboard checks against the
reference model and `a_unused_ops` checks independently.

**Coverage report note:** the HTML coverage report in section 4 is from the plain testbench run. For the UVM run, Vivado's
`xcrg` report generator terminated with an internal exception while restoring the database, so only the coverage
percentage printed by `alu_cov.sv` is available for the UVM run. The covergroup is the same in both runs.
