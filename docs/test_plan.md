# ALU Verification Test Plan

| | |
|---|---|
| **DUT** | `rtl/alu.sv` (parameterized combinational ALU, verified at `WIDTH = 8`) |
| **Tools** | Xilinx Vivado / xsim, SystemVerilog, UVM 1.2 (bundled with xsim) |
| **Verification methods** | Self-checking testbench, UVM environment, SVA assertions, functional coverage |

## 1. Scope

**In scope:** all 12 defined operations, flag generation (carry/borrow, zero, signed overflow),
behaviour of unused opcodes, shift-amount decoding, and X/Z-free outputs.

**Out of scope:** timing/synthesis QoR, `WIDTH` values other than 8 (the reference model is 8-bit),
power, and gate-level simulation.

## 2. Features and specification

| ID | Feature | Specification |
|----|---------|---------------|
| F1 | ADD | `y = a + b` (low 8 bits); `carry` = carry-out; `overflow` = signed overflow |
| F2 | SUB | `y = a - b`; `carry` = borrow (`a < b` unsigned); `overflow` = signed overflow |
| F3 | Logic | AND, OR, XOR, NOT (`~a`) |
| F4 | Shifts | SLL, SRL, SRA by `b[2:0]` (only the low 3 bits of `b` are used) |
| F5 | Compare | EQ, LT, GT (unsigned); result is 1 in bit 0, other bits 0 |
| F6 | Zero flag | `zero = (result == 0)` for every opcode |
| F7 | Flag isolation | `carry` and `overflow` are 0 for every opcode except ADD/SUB |
| F8 | Unused opcodes | opcodes 12-15 give `result = 0`, `zero = 1`, other flags 0 |

## 3. Verification environment

| Component | File | Role |
|-----------|------|------|
| Reference model | `rtl/alu_defs_pkg.sv` (`alu_ref`) | Golden result + flags, written with 32-bit integer maths (independent of the RTL) |
| Directed/exhaustive TB | `tb/alu_tb.sv` | Applies stimulus, compares DUT vs model, counts errors, prints PASS/FAIL |
| Assertions | `tb/alu_sva.sv` | Property checks bound into the DUT |
| Coverage | `tb/alu_cov.sv` | Covergroup bound into the DUT; used by both the plain and the UVM run |
| UVM environment | `uvm/alu_uvm_pkg.sv` | Sequences → driver → DUT → monitor → scoreboard |

## 4. Test cases

**Checked by:** TB = model comparison in the testbench / UVM scoreboard; SVA = assertion in `alu_sva.sv`.

### 4.1 Directed test cases (`alu_tb.sv` section 1; also covered by `alu_directed_seq` in UVM)

| TC ID | Feature | Stimulus (a, b, op) | Expected | Checked by |
|-------|---------|---------------------|----------|-----------|
| ALU-TC-01 | ADD carry + zero | FF, 01, ADD | y=00, c=1, z=1, v=0 | TB, SVA `a_add` |
| ALU-TC-02 | ADD signed overflow | 7F, 01, ADD | y=80, c=0, z=0, v=1 | TB, SVA `a_add_ovf` |
| ALU-TC-03 | ADD carry + overflow + zero | 80, 80, ADD | y=00, c=1, z=1, v=1 | TB, SVA |
| ALU-TC-04 | ADD with zero operand | any a, 00, ADD | y=a, c=0, v=0 | SVA `a_add_zero_operand` |
| ALU-TC-05 | SUB borrow | 00, 01, SUB | y=FF, c=1, z=0, v=0 | TB, SVA `a_sub` |
| ALU-TC-06 | SUB signed overflow | 80, 01, SUB | y=7F, c=0, v=1 | TB, SVA |
| ALU-TC-07 | SUB equal operands | 55, 55, SUB | y=00, c=0, z=1, v=0 | TB, SVA `a_sub_equal` |
| ALU-TC-08 | AND / OR / XOR | corner pairs (00, FF, 55, AA, 7F, 80) | bitwise result, flags 0 | TB, SVA `a_and/a_or/a_xor_self` |
| ALU-TC-09 | NOT | AA, x, NOT | y=55 | TB, SVA `a_not` |
| ALU-TC-10 | SLL max shift | 01, 07, SLL | y=80 | TB, SVA `a_sll_lsb` |
| ALU-TC-11 | SRL zero fill | 80, 02, SRL | y=20 | TB, SVA `a_srl_msb` |
| ALU-TC-12 | SRA sign extension | 80, 02, SRA | y=E0 | TB, SVA `a_sra_sign` |
| ALU-TC-13 | Shift by zero | a, 00, SLL/SRL/SRA | y=a | SVA `a_shift_zero` |
| ALU-TC-14 | Shift amount decoding | a, 08, SLL (low 3 bits = 0) | y=a (b[7:3] ignored) | TB (exhaustive) |
| ALU-TC-15 | EQ | 12, 12, EQ | y=01 | TB, SVA `a_eq` |
| ALU-TC-16 | LT / GT unsigned | 01, FF, LT and FF, 01, GT | y=01 for both | TB, SVA `a_lt/a_gt` |
| ALU-TC-17 | Compare is unsigned | 80, 7F, LT | y=00 (0x80 > 0x7F unsigned) | TB |
| ALU-TC-18 | Compare result width | any, EQ/LT/GT | y[7:1] = 0 | SVA `a_cmp_1bit` |
| ALU-TC-19 | Zero flag, all ops | operands giving y=0 / y≠0 for each op | zero = (y==0) | SVA `a_zero_flag`, coverage `x_op_zero` |
| ALU-TC-20 | Flag isolation | logic/shift/compare ops with any data | c=0, v=0 | SVA `a_flags_only_addsub` |
| ALU-TC-21 | Unused opcodes | any a, b, op = 12..15 | y=00, z=1, c=0, v=0 | TB (exhaustive), SVA `a_unused_ops` |
| ALU-TC-22 | No X/Z on outputs | all known inputs | outputs fully known | SVA `a_no_x` |

### 4.2 Exhaustive and random test cases

| TC ID | Description | Size | Checked by |
|-------|-------------|------|-----------|
| ALU-TC-30 | **Exhaustive sweep**: every opcode 0-15 × all 256 × 256 operand pairs (`alu_tb.sv` section 2) | 1,048,576 vectors | TB + SVA |
| ALU-TC-31 | **Random vectors** (`alu_tb.sv` section 3) | 5,000 vectors | TB + SVA |
| ALU-TC-32 | **UVM directed**: `alu_directed_test` - 12 ops × 7 corner values (00, 01, 7F, 80, FF, 55, AA) squared | 588 transactions | Scoreboard + SVA + coverage |
| ALU-TC-33 | **UVM constrained random**: `alu_rand_test` - directed sequence, then 3,000 randomized items with operands biased to 00/FF/7F/80, opcodes 0-11 (95 %) and unused opcodes 12-15 (5 %) | 3,588 transactions | Scoreboard + SVA + coverage |

## 5. Assertions (`tb/alu_sva.sv`)

| Assertion | Property |
|-----------|----------|
| `a_no_x` | outputs never X/Z when inputs are known |
| `a_zero_flag` | `zero == (result == 0)` |
| `a_flags_only_addsub` | carry/overflow only possible for ADD/SUB |
| `a_unused_ops` | opcodes 12-15 return 0 |
| `a_add`, `a_sub` | `{carry,result}` equals the 9-bit sum / difference |
| `a_sub_equal` | `a - a` = 0, no borrow, no overflow |
| `a_add_ovf` | overflow matches the sign rule |
| `a_add_zero_operand` | `a + 0 = a`, no flags |
| `a_and`, `a_or`, `a_xor_self`, `a_not` | bitwise relationships |
| `a_shift_zero`, `a_srl_msb`, `a_sll_lsb`, `a_sra_sign` | shift behaviour |
| `a_cmp_1bit`, `a_eq`, `a_lt`, `a_gt` | compare result width and value |

### 5.1 Error-injection test cases

Run with `-testplusarg BUG=<n>`; details in `docs/error_injection.md`. Pass = the run reports `BUG <n> DETECTED`.

| TC ID | BUG | Injected fault | Expected detector |
|-------|-----|----------------|-------------------|
| ALU-TC-40 | 1 | ADD carry-out lost | model compare, `a_add` |
| ALU-TC-41 | 2 | SUB uses ADD overflow rule | model compare, `a_sub_ovf` |
| ALU-TC-42 | 3 | SRA as logical shift | model compare, `a_sra_sign` |
| ALU-TC-43 | 4 | LT signed instead of unsigned | model compare, `a_lt` |
| ALU-TC-44 | 5 | zero flag ignores MSB | model compare, `a_zero_flag` |
| ALU-TC-45 | 6 | carry leaks on AND | model compare, `a_flags_only_addsub` |
| ALU-TC-46 | 7 | unused opcode 12 returns `a` | model compare, `a_unused_ops` (needs opcodes 12-15: plain TB and `alu_rand_test` only) |
| ALU-TC-47 | 8 | SUB borrow set when `a == b` | model compare, `a_sub_equal`, `a_sub` |

## 6. Functional coverage plan

| Coverpoint / cross | Goal |
|--------------------|------|
| `cp_op` | every opcode 0-11 exercised |
| `cp_unused` | every unused opcode 12-15 exercised |
| `cp_a`, `cp_b` | operand classes: 00, 01, 7F, 80, FF, low range, high range |
| `cp_c`, `cp_z`, `cp_v` | each flag seen as 0 and 1 |
| `x_op_zero` | every opcode produces a zero and a non-zero result |
| `x_addsub_flags` | all 4 carry/overflow combinations for ADD and for SUB |
| `x_op_a_corner` | every opcode with every corner value of operand A |

**Coverage goal:** 100 % functional coverage (`tb/alu_cov.sv`) in the plain run and in `alu_rand_test`. The coverage file is separate from the testbench and prints `[ALU_COV] functional coverage = xx %` at the end of the simulation. `alu_directed_test` alone is expected to be below 100 % (it never applies opcodes 12-15).

## 7. Entry / exit criteria

- **Entry:** RTL compiles with no errors in Vivado; testbench and assertions compile.
- **Exit (all must hold):**
  1. `alu_tb` reports `errors=0` / `TEST PASSED`.
  2. `alu_rand_test` and `alu_directed_test` report `*** ALU TEST PASSED ***` with zero `UVM_ERROR`.
  3. No assertion failures.
  4. Functional coverage goal met (`[ALU_COV]` line).
  5. Every injected bug (section 5.1) is detected - none reports `ESCAPED`.
  6. Synthesis shows no inferred latches.

## 8. How to run

See `README.md`. Plain: top = `alu_tb`. UVM: top = `alu_uvm_top`, tests `alu_directed_test` / `alu_rand_test`
(select with `-testplusarg UVM_TESTNAME=<test>`).

## 9. Results (fill in after running in Vivado)

| Run | Vectors | Errors | Assertion failures | Coverage | Status |
|-----|---------|--------|--------------------|----------|--------|
| `alu_tb` | | | | | |
| `alu_tb` + BUG 1..8 (each) | | | | n/a | DETECTED / ESCAPED |
| `alu_directed_test` | | | | | |
| `alu_rand_test` | | | | | |
