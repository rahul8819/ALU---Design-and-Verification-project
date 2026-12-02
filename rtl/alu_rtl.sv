`timescale 1ns/1ps
// -----------------------------------------------------------------------------
//   alu_rtl.sv : parameterized combinational ALU
//   result     : operation result
//   carry      : carry-out (ADD) / borrow (SUB), 0 otherwise
//   zero       : result == 0
//   overflow   : signed overflow (ADD/SUB), 0 otherwise
// -----------------------------------------------------------------------------
module alu_rtl
  import alu_pkg::*;
#(
  parameter int WIDTH = 8
)(
  input  logic [WIDTH-1:0] a,
  input  logic [WIDTH-1:0] b,
  input  logic [3:0]       op,
  output logic [WIDTH-1:0] result,
  output logic             carry,
  output logic             zero,
  output logic             overflow
);

  localparam int SH_W = $clog2(WIDTH);  //No. of bits required to represent shift amount

  logic [WIDTH:0]   sum;      // one extra bit captures carry / borrow
  logic [SH_W-1:0]  shamt;   // shift amount

  assign shamt = b[SH_W-1:0];

  always_comb begin
    result   = '0;
    carry    = 1'b0;
    overflow = 1'b0;
    sum      = '0;

    case (op)
      OP_ADD: begin
        sum      = {1'b0, a} + {1'b0, b};
        result   = sum[WIDTH-1:0];
        carry    = sum[WIDTH];
        overflow = (a[WIDTH-1] == b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]);
      end
      OP_SUB: begin
        sum      = {1'b0, a} - {1'b0, b};
        result   = sum[WIDTH-1:0];
        carry    = sum[WIDTH];                       // borrow (a < b)
        overflow = (a[WIDTH-1] != b[WIDTH-1]) && (result[WIDTH-1] != a[WIDTH-1]);
      end
      OP_AND: result = a & b;
      OP_OR : result = a | b;
      OP_XOR: result = a ^ b;
      OP_NOT: result = ~a;
      OP_SLL: result = a << shamt;
      OP_SRL: result = a >> shamt;
      OP_SRA: result = WIDTH'($signed(a) >>> shamt);
      OP_EQ : result = {{(WIDTH-1){1'b0}}, (a == b)};
      OP_LT : result = {{(WIDTH-1){1'b0}}, (a <  b)};
      OP_GT : result = {{(WIDTH-1){1'b0}}, (a >  b)};
      default: result = '0;
    endcase

    zero = (result == '0);
  end

endmodule
