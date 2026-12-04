# 8-bit ALU — Design & Verification (SystemVerilog / UVM)

Parameterized combinational ALU (default 8-bit) with arithmetic, logical, shift and comparison
operations, plus carry / zero / signed-overflow flags.

| op | name | result | flags |
|----|------|--------|-------|
| 0  | ADD  | a + b | carry = carry-out, overflow = signed overflow |
| 1  | SUB  | a - b | carry = borrow, overflow = signed overflow |
| 2-4| AND / OR / XOR | bitwise | – |
| 5  | NOT  | ~a | – |
| 6-8| SLL / SRL / SRA | a shifted by b[2:0] | – |
| 9-11 | EQ / LT / GT | 1-bit compare (unsigned) in bit 0 | – |
| 12-15 | unused | 0 | zero = 1 |

`zero` is set whenever `result == 0`.

## Layout
```
rtl/  alu_defs_pkg.sv   opcodes + golden reference model
      alu.sv            DUT
tb/   alu_tb.sv         self-checking TB: directed + exhaustive (16 ops x 65,536 pairs) + random
      alu_sva.sv        assertion checker bound into the DUT (simulation only)
      alu_cov.sv        functional coverage (covergroup) bound into the DUT (simulation only)
uvm/  alu_if.sv         interface (clocking blocks)
      alu_uvm_pkg.sv    item, sequences, driver, monitor, scoreboard, agent, env, tests
      alu_uvm_top.sv    UVM top
docs/ test_plan.md      verification plan: features, test cases, assertions, coverage, exit criteria
      error_injection.md  8 deliberate bugs (+BUG=n) and how each is detected
```

## Run (Vivado xsim)
1. Design sources: `rtl/alu_defs_pkg.sv`, `rtl/alu.sv`
2. Directed TB: add `tb/alu_tb.sv`, `tb/alu_sva.sv` and `tb/alu_cov.sv` as simulation sources, set top = `alu_tb`, run behavioral simulation.
3. UVM: add `uvm/*.sv`, `tb/alu_sva.sv` and `tb/alu_cov.sv` as simulation sources, set top = `alu_uvm_top`, and set
   `-L uvm` for xvlog and xelab (see steps in chat/notes). Tests: `alu_directed_test`, `alu_rand_test`.

## Error injection
Run with `-testplusarg BUG=<1..8>` to switch on a deliberate bug; the testbench must report `BUG <n> DETECTED`.
See `docs/error_injection.md`.
