`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_sva.sv : assertion checker for the ALU, bound into every alu instance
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

  int unsigned fail_cnt = 0;
  function automatic void fail(input string name, input string msg);
    fail_cnt++;
    if (fail_cnt <= 10)
      $error("ALU_SVA %s failed: %s | op=%0d a=0x%02h b=0x%02h y=0x%02h c=%b z=%b v=%b",
             name, msg, op, a, b, result, carry, zero, overflow);
  endfunction

  always @(a or b or op) begin
    #0.5;
    if (!$isunknown({a, b, op})) begin

      // ---- generic
      a_no_x : assert (!$isunknown({result, carry, zero, overflow}))
        else fail("a_no_x", "X/Z on outputs");

      a_zero_flag : assert (zero == (result == '0))
        else fail("a_zero_flag", "zero flag does not match result");

      a_flags_only_addsub : assert ((op == OP_ADD || op == OP_SUB) || (!carry && !overflow))
        else fail("a_flags_only_addsub", "carry/overflow set for a non add/sub op");

      a_unused_ops : assert (op <= OP_GT || result == '0)
        else fail("a_unused_ops", "unused opcode gave non-zero result");

      // ---- arithmetic
      a_add : assert (op != OP_ADD || ({carry, result} == ({1'b0, a} + {1'b0, b})))
        else fail("a_add", "ADD result/carry wrong");

      a_sub : assert (op != OP_SUB || ({carry, result} == ({1'b0, a} - {1'b0, b})))
        else fail("a_sub", "SUB result/borrow wrong");

      a_sub_equal : assert (!(op == OP_SUB && a == b) || (result == '0 && !carry && !overflow))
        else fail("a_sub_equal", "a-a must be 0 with no borrow/overflow");

      a_add_ovf : assert (op != OP_ADD || (overflow == ((a[WIDTH-1] == b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))))
        else fail("a_add_ovf", "ADD overflow flag wrong");

      a_sub_ovf : assert (op != OP_SUB || (overflow == ((a[WIDTH-1] != b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))))
        else fail("a_sub_ovf", "SUB overflow flag wrong");

      a_add_zero_operand : assert (!(op == OP_ADD && b == '0) || (result == a && !carry && !overflow))
        else fail("a_add_zero_operand", "a+0 must equal a");

      // ---- logic
      a_and : assert (op != OP_AND || ((result & ~a) == '0 && (result & ~b) == '0 && ((a & b) & ~result) == '0))
        else fail("a_and", "AND wrong");
      a_or  : assert (op != OP_OR  || ((a & ~result) == '0 && (b & ~result) == '0 && (result & ~(a | b)) == '0))
        else fail("a_or", "OR wrong");
      a_xor_self : assert (!(op == OP_XOR && a == b) || result == '0)
        else fail("a_xor_self", "a^a must be 0");
      a_not : assert (op != OP_NOT || ((result ^ a) == {WIDTH{1'b1}}))
        else fail("a_not", "NOT wrong");

      // ---- shifts
      a_shift_zero : assert (!((op == OP_SLL || op == OP_SRL || op == OP_SRA) && shamt == '0) || result == a)
        else fail("a_shift_zero", "shift by 0 must return a");
      a_srl_msb : assert (!(op == OP_SRL && shamt != '0) || result[WIDTH-1] == 1'b0)
        else fail("a_srl_msb", "SRL must shift in zeros");
      a_sll_lsb : assert (!(op == OP_SLL && shamt != '0) || result[0] == 1'b0)
        else fail("a_sll_lsb", "SLL must shift in zeros");
      a_sra_sign : assert (op != OP_SRA || result[WIDTH-1] == a[WIDTH-1])
        else fail("a_sra_sign", "SRA must keep the sign bit");

      // ---- comparisons
      a_cmp_1bit : assert (!(op == OP_EQ || op == OP_LT || op == OP_GT) || (result[WIDTH-1:1] == '0))
        else fail("a_cmp_1bit", "compare result must be 1 bit");
      a_eq : assert (op != OP_EQ || (result[0] == (a == b)))
        else fail("a_eq", "EQ wrong");
      a_lt : assert (op != OP_LT || (result[0] == (a < b)))
        else fail("a_lt", "LT (unsigned) wrong");
      a_gt : assert (op != OP_GT || (result[0] == (a > b)))
        else fail("a_gt", "GT (unsigned) wrong");
    end
  end

  final $display("[ALU_SVA] total assertion failures = %0d", fail_cnt);
endmodule

// Attach the checker to every alu instance without touching the RTL
bind alu_rtl alu_sva #(.WIDTH(WIDTH)) u_alu_sva (.*);
