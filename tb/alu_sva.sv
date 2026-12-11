`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_sva.sv : assertion checker for the ALU, bound into every alu instance
//              (SIMULATION ONLY - add as a simulation source, never as design source)
//
// The ALU is purely combinational, so there is no clock: the checker re-evaluates
// 0.5 ns after any input change, when the outputs have settled. Each assertion is
// guarded by the condition under which it applies, so the "passes" counter in the
// end-of-simulation table counts real (non-vacuous) checks.
// Only the first 10 failures are printed.
// -----------------------------------------------------------------------------
module alu_sva #(
  parameter int WIDTH = 8
)(
  input logic [WIDTH-1:0] a,
  input logic [WIDTH-1:0] b,
  input logic [3:0]       op,
  input logic [WIDTH-1:0] result,
  input logic             carry,
  input logic             zero,
  input logic             overflow
);
  import alu_pkg::*;

  localparam int SH_W = $clog2(WIDTH);
  logic [SH_W-1:0] shamt;
  assign shamt = b[SH_W-1:0];

  // ---- bookkeeping (per assertion: passes and failures)
  int unsigned pass_n [string];
  int unsigned fail_n [string];
  int unsigned fail_cnt = 0;

  function automatic void pass(input string name);
    if (!pass_n.exists(name)) pass_n[name] = 0;
    pass_n[name]++;
  endfunction

  function automatic void fail(input string name, input string msg);
    if (!fail_n.exists(name)) fail_n[name] = 0;
    fail_n[name]++;
    fail_cnt++;
    if (fail_cnt <= 10)
      $error("ALU_SVA %s failed: %s | op=%0d a=0x%02h b=0x%02h y=0x%02h c=%b z=%b v=%b",
             name, msg, op, a, b, result, carry, zero, overflow);
  endfunction

  always @(a or b or op) begin
    #0.5;
    if (!$isunknown({a, b, op})) begin

      // ---- generic
      a_no_x : assert (!$isunknown({result, carry, zero, overflow})) pass("a_no_x");
        else fail("a_no_x", "X/Z on outputs");

      a_zero_flag : assert (zero == (result == '0)) pass("a_zero_flag");
        else fail("a_zero_flag", "zero flag does not match result");

      if (op != OP_ADD && op != OP_SUB)
        a_flags_only_addsub : assert (!carry && !overflow) pass("a_flags_only_addsub");
          else fail("a_flags_only_addsub", "carry/overflow set for a non add/sub op");

      if (op > OP_GT)
        a_unused_ops : assert (result == '0) pass("a_unused_ops");
          else fail("a_unused_ops", "unused opcode gave non-zero result");

      // ---- arithmetic
      if (op == OP_ADD) begin
        a_add : assert ({carry, result} == ({1'b0, a} + {1'b0, b})) pass("a_add");
          else fail("a_add", "ADD result/carry wrong");
        a_add_ovf : assert (overflow == ((a[WIDTH-1] == b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))) pass("a_add_ovf");
          else fail("a_add_ovf", "ADD overflow flag wrong");
      end
      if (op == OP_ADD && b == '0)
        a_add_zero_operand : assert (result == a && !carry && !overflow) pass("a_add_zero_operand");
          else fail("a_add_zero_operand", "a+0 must equal a");

      if (op == OP_SUB) begin
        a_sub : assert ({carry, result} == ({1'b0, a} - {1'b0, b})) pass("a_sub");
          else fail("a_sub", "SUB result/borrow wrong");
        a_sub_ovf : assert (overflow == ((a[WIDTH-1] != b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))) pass("a_sub_ovf");
          else fail("a_sub_ovf", "SUB overflow flag wrong");
      end
      if (op == OP_SUB && a == b)
        a_sub_equal : assert (result == '0 && !carry && !overflow) pass("a_sub_equal");
          else fail("a_sub_equal", "a-a must be 0 with no borrow/overflow");

      // ---- logic
      if (op == OP_AND)
        a_and : assert ((result & ~a) == '0 && (result & ~b) == '0 && ((a & b) & ~result) == '0) pass("a_and");
          else fail("a_and", "AND wrong");
      if (op == OP_OR)
        a_or : assert ((a & ~result) == '0 && (b & ~result) == '0 && (result & ~(a | b)) == '0) pass("a_or");
          else fail("a_or", "OR wrong");
      if (op == OP_XOR && a == b)
        a_xor_self : assert (result == '0) pass("a_xor_self");
          else fail("a_xor_self", "a^a must be 0");
      if (op == OP_NOT)
        a_not : assert ((result ^ a) == {WIDTH{1'b1}}) pass("a_not");
          else fail("a_not", "NOT wrong");

      // ---- shifts
      if ((op == OP_SLL || op == OP_SRL || op == OP_SRA) && shamt == '0)
        a_shift_zero : assert (result == a) pass("a_shift_zero");
          else fail("a_shift_zero", "shift by 0 must return a");
      if (op == OP_SRL && shamt != '0)
        a_srl_msb : assert (result[WIDTH-1] == 1'b0) pass("a_srl_msb");
          else fail("a_srl_msb", "SRL must shift in zeros");
      if (op == OP_SLL && shamt != '0)
        a_sll_lsb : assert (result[0] == 1'b0) pass("a_sll_lsb");
          else fail("a_sll_lsb", "SLL must shift in zeros");
      if (op == OP_SRA)
        a_sra_sign : assert (result[WIDTH-1] == a[WIDTH-1]) pass("a_sra_sign");
          else fail("a_sra_sign", "SRA must keep the sign bit");

      // ---- comparisons
      if (op == OP_EQ || op == OP_LT || op == OP_GT)
        a_cmp_1bit : assert (result[WIDTH-1:1] == '0) pass("a_cmp_1bit");
          else fail("a_cmp_1bit", "compare result must be 1 bit");
      if (op == OP_EQ)
        a_eq : assert (result[0] == (a == b)) pass("a_eq");
          else fail("a_eq", "EQ wrong");
      if (op == OP_LT)
        a_lt : assert (result[0] == (a < b)) pass("a_lt");
          else fail("a_lt", "LT (unsigned) wrong");
      if (op == OP_GT)
        a_gt : assert (result[0] == (a > b)) pass("a_gt");
          else fail("a_gt", "GT (unsigned) wrong");
    end
  end

  // ---- end-of-simulation assertion summary
  final begin
    $display("[ALU_SVA] ---------------- assertion summary ----------------");
    $display("[ALU_SVA] %-22s %10s %10s", "assertion", "passes", "failures");
    foreach (pass_n[k])
      $display("[ALU_SVA] %-22s %10d %10d", k, pass_n[k], fail_n.exists(k) ? fail_n[k] : 0);
    foreach (fail_n[k])
      if (!pass_n.exists(k)) $display("[ALU_SVA] %-22s %10d %10d", k, 0, fail_n[k]);
    $display("[ALU_SVA] total assertion failures = %0d", fail_cnt);
  end
endmodule

// Attach the checker to every alu instance without touching the RTL
bind alu_rtl alu_sva #(.WIDTH(WIDTH)) u_alu_sva (.*);
