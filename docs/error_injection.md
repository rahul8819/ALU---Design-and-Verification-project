# ALU Error Injection

Purpose: prove that the testbench, scoreboard and assertions really **detect** bugs, not just pass on a correct design.
`rtl/alu.sv` contains 8 deliberate bugs, each switched on at run time by a plusarg. With no plusarg (or `BUG=0`) the
design is correct. The hooks exist only in simulation: Vivado defines `SYNTHESIS`, so synthesis sees the clean design.

## How to run in Vivado

Set the plusarg in the Tcl console, then relaunch the simulation (Run Behavioral Simulation):

```tcl
# plain testbench (top = alu_tb)
set_property -name {xsim.simulate.xsim.more_options} -value {-testplusarg BUG=3} -objects [get_filesets sim_1]

# UVM (top = alu_uvm_top): keep the test name as well
set_property -name {xsim.simulate.xsim.more_options} -value {-testplusarg UVM_TESTNAME=alu_rand_test -testplusarg BUG=3} -objects [get_filesets sim_1]

# back to the correct design
set_property -name {xsim.simulate.xsim.more_options} -value {} -objects [get_filesets sim_1]
```

Expected output for a bug run (plain testbench):

```
[ALU_TB] *** ERROR INJECTION ACTIVE: BUG=3 - failures are EXPECTED ***
ERROR: ALU_SVA a_sra_sign failed: SRA must keep the sign bit | op=8 a=0x80 ...
[ALU_TB] checks=1053589 errors=<many>
[ALU_TB] ==> BUG 3 DETECTED (testbench caught the injected bug)
[ALU_SVA] total assertion failures = <many>
```

UVM prints `*** BUG 3 DETECTED (scoreboard caught the injected bug) ***`. If a bug is **not** caught the message says
`ESCAPED` - that would be a hole in the verification. Only the first 10 mismatches / assertion failures are printed.

## Bug catalogue

| BUG | Injected fault | Spec rule violated | Caught by (plain TB) |
|-----|----------------|--------------------|----------------------|
| 1 | ADD carry-out always 0 | F1 | model compare, SVA `a_add` |
| 2 | SUB uses ADD's overflow rule | F2 | model compare, SVA `a_sub_ovf` |
| 3 | SRA implemented as logical shift | F4 | model compare, SVA `a_sra_sign` |
| 4 | LT compares as signed | F5 (unsigned compare) | model compare, SVA `a_lt` |
| 5 | zero flag ignores the MSB | F6 | model compare, SVA `a_zero_flag` |
| 6 | carry flag leaks on AND (`a[0] & b[0]`) | F7 | model compare, SVA `a_flags_only_addsub` |
| 7 | unused opcode 12 returns `a` instead of 0 | F8 | model compare, SVA `a_unused_ops` |
| 8 | SUB sets borrow when `a == b` | F2 | model compare, SVA `a_sub_equal`, `a_sub` |

Plain testbench: all 8 bugs were detected (checked in simulation outside Vivado), and the correct design passes.

## Expected behaviour in the UVM tests

| Test | Bugs it should detect |
|------|-----------------------|
| `alu_rand_test` | all 8 |
| `alu_directed_test` | 1-6 and 8. **BUG 7 escapes**: the directed sequence only uses opcodes 0-11, so unused opcode 12 is never applied. The random test catches it (opcodes 12-15 are generated 5 % of the time). |

This is a useful result to explain in an interview: directed tests alone leave a hole that constrained-random closes.
