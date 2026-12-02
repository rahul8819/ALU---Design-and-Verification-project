`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_pkg.sv : opcodes + golden reference model shared by RTL and testbenches
// -----------------------------------------------------------------------------
package alu_pkg;

  typedef enum logic [3:0] {
    OP_ADD = 4'd0,   // y = a + b            (carry = carry-out, overflow = signed overflow)
    OP_SUB = 4'd1,   // y = a - b            (carry = borrow,    overflow = signed overflow)
    OP_AND = 4'd2,
    OP_OR  = 4'd3,
    OP_XOR = 4'd4,
    OP_NOT = 4'd5,   // y = ~a
    OP_SLL = 4'd6,   // y = a << b[2:0]
    OP_SRL = 4'd7,   // y = a >> b[2:0]   (logical)
    OP_SRA = 4'd8,   // y = a >>> b[2:0]  (arithmetic)
    OP_EQ  = 4'd9,   // y = (a == b)
    OP_LT  = 4'd10,  // y = (a <  b) unsigned
    OP_GT  = 4'd11   // y = (a >  b) unsigned
  } alu_op_e;        // 12..15 are unused: y = 0, all flags 0 (except zero = 1)

  typedef struct packed {
    logic [7:0] y;  //expected result
    logic       c;  //expected carry or borrow
    logic       z;  //expected zero flag
    logic       v;  //expected overflow
  } alu_exp_t;

  // Golden model for the 8-bit ALU. Written with 32-bit integers on purpose so it
  // is structurally different from the RTL (an independent check, not a copy).
  function automatic alu_exp_t alu_ref(input logic [7:0] a, input logic [7:0] b,
                                       input logic [3:0] op);
    alu_exp_t e;
    int ia, ib, sa, sb, sh;
    ia = a;           // unsigned value 0..255
    ib = b;
    sa = $signed(a);  // signed value -128..127
    sb = $signed(b);
    sh = b[2:0];      // shift amount
    e  = '0;
    case (op)
      OP_ADD: begin e.y = 8'(ia + ib); e.c = ((ia + ib) > 255);
                    e.v = ((sa + sb) > 127) || ((sa + sb) < -128); end
      OP_SUB: begin e.y = 8'(ia - ib); e.c = (ia < ib);
                    e.v = ((sa - sb) > 127) || ((sa - sb) < -128); end
      OP_AND: e.y = a & b;
      OP_OR : e.y = a | b;
      OP_XOR: e.y = a ^ b;
      OP_NOT: e.y = ~a;
      OP_SLL: e.y = 8'(ia << sh);
      OP_SRL: e.y = 8'(ia >> sh);
      OP_SRA: e.y = 8'(sa >>> sh);
      OP_EQ : e.y = 8'(ia == ib);
      OP_LT : e.y = 8'(ia <  ib);
      OP_GT : e.y = 8'(ia >  ib);
      default: e.y = 8'h00;
    endcase
    e.z = (e.y == 8'h00);
    return e;
  endfunction

endpackage
