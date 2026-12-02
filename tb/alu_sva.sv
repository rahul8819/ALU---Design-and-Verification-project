`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_sva.sv : assertion checker for the ALU, bound into every alu instance
//              (SIMULATION ONLY - add as a simulation source, never as design source)
//
// The ALU is purely combinational, so there is no clock: the checker re-evaluates
// 0.5 ns after any input change, when the outputs have settled. Each assertion is
// a property of the *behaviour* (not a copy of the RTL expression).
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

  always @(a or b or op) begin
    #1;
    if (!$isunknown({a, b, op})) begin

      // ---- generic
      a_no_x : assert (!$isunknown({result, carry, zero, overflow}))
        else $error("ALU_SVA: X/Z on outputs op=%0d a=%h b=%h", op, a, b);

      a_zero_flag : assert (zero == (result == '0))
        else $error("ALU_SVA: zero flag wrong: result=%h zero=%b", result, zero);

      a_flags_only_addsub : assert ((op == OP_ADD || op == OP_SUB) || (!carry && !overflow))
        else $error("ALU_SVA: carry/overflow set for non add/sub op=%0d", op);

      a_unused_ops : assert (op <= OP_GT || result == '0)
        else $error("ALU_SVA: unused opcode %0d gave non-zero result", op);

      // ---- arithmetic
      a_add : assert (op != OP_ADD || ({carry, result} == ({1'b0, a} + {1'b0, b})))
        else $error("ALU_SVA: ADD wrong a=%h b=%h -> c=%b y=%h", a, b, carry, result);

      a_sub : assert (op != OP_SUB || ({carry, result} == ({1'b0, a} - {1'b0, b})))
        else $error("ALU_SVA: SUB wrong a=%h b=%h -> c=%b y=%h", a, b, carry, result);

      a_sub_equal : assert (!(op == OP_SUB && a == b) || (result == '0 && !carry && !overflow))
        else $error("ALU_SVA: a-a must be 0 with no borrow/overflow");

      a_add_ovf : assert (op != OP_ADD || (overflow == ((a[WIDTH-1] == b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))))
        else $error("ALU_SVA: ADD overflow flag wrong a=%h b=%h", a, b);
        
      a_sub_ovf : assert (op != OP_SUB || (overflow == ((a[WIDTH-1] != b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]))))
        else $error("ALU_SVA: SUB overflow flag wrong");  

      a_add_zero_operand : assert (!(op == OP_ADD && b == '0) || (result == a && !carry && !overflow))
        else $error("ALU_SVA: a+0 must equal a");

      // ---- logic
      a_and : assert (op != OP_AND || ((result & ~a) == '0 && (result & ~b) == '0 && ((a & b) & ~result) == '0))
        else $error("ALU_SVA: AND wrong");
      a_or  : assert (op != OP_OR  || ((a & ~result) == '0 && (b & ~result) == '0 && (result & ~(a | b)) == '0))
        else $error("ALU_SVA: OR wrong");
      a_xor_self : assert (!(op == OP_XOR && a == b) || result == '0)
        else $error("ALU_SVA: a^a must be 0");
      a_not : assert (op != OP_NOT || ((result ^ a) == {WIDTH{1'b1}}))
        else $error("ALU_SVA: NOT wrong");

      // ---- shifts
      a_shift_zero : assert (!((op == OP_SLL || op == OP_SRL || op == OP_SRA) && shamt == '0) || result == a)
        else $error("ALU_SVA: shift by 0 must return a");
      a_srl_msb : assert (!(op == OP_SRL && shamt != '0) || result[WIDTH-1] == 1'b0)
        else $error("ALU_SVA: SRL must shift in zeros");
      a_sra_sign : assert (op != OP_SRA || result[WIDTH-1] == a[WIDTH-1])
        else $error("ALU_SVA: SRA must keep the sign bit");
      a_sll_lsb : assert (!(op == OP_SLL && shamt != '0) || result[0] == 1'b0)
        else $error("ALU_SVA: SLL must shift in zeros");

      // ---- comparisons
      a_cmp_1bit : assert (!(op == OP_EQ || op == OP_LT || op == OP_GT) || (result[WIDTH-1:1] == '0))
        else $error("ALU_SVA: compare result must be 1 bit");
      a_eq : assert (op != OP_EQ || (result[0] == (a == b)))
        else $error("ALU_SVA: EQ wrong");
      a_lt : assert (op != OP_LT || (result[0] == (a < b)))
        else $error("ALU_SVA: LT wrong");
      a_gt : assert (op != OP_GT || (result[0] == (a > b)))
        else $error("ALU_SVA: GT wrong");
    end
  end
endmodule

// Attach the checker to every alu instance without touching the RTL
bind alu_rtl alu_sva #(.WIDTH(WIDTH)) u_alu_sva (.*);
