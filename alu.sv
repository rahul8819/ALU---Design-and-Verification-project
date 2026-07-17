//=============================================================
// File: alu.sv
// Project: 8-bit ALU - RTL Design
// Description: Combinational ALU supporting arithmetic, logical,
//                        shift and comparison operations with status flags.
//=============================================================
import alu_pkg::*;
module alu #(
    parameter int WIDTH = 8
) (
    input  logic [3:0]        opcode,
    input  logic [WIDTH-1:0]  a,
    input  logic [WIDTH-1:0]  b,

    output logic [WIDTH-1:0]  result,
    output logic              zero,      // result == 0
    output logic              carry,     // carry-out / borrow
    output logic              overflow,  // signed overflow
    output logic              negative   // MSB of result
);

    logic [WIDTH:0] add_ext, sub_ext; // extra bit to catch carry/borrow

    always_comb begin
        // Defaults every cycle - avoids unintended latches
        result   = '0;
        carry    = 1'b0;
        overflow = 1'b0;
        add_ext  = '0;
        sub_ext  = '0;

        case (opcode)
            ALU_ADD: begin
                add_ext  = {1'b0, a} + {1'b0, b};
                result   = add_ext[WIDTH-1:0];
                carry    = add_ext[WIDTH];
                overflow = (a[WIDTH-1] == b[WIDTH-1]) &&
                           (result[WIDTH-1] != a[WIDTH-1]);
            end

            ALU_SUB: begin
                sub_ext  = {1'b0, a} - {1'b0, b};
                result   = sub_ext[WIDTH-1:0];
                carry    = sub_ext[WIDTH]; // borrow
                overflow = (a[WIDTH-1] != b[WIDTH-1]) &&
                           (result[WIDTH-1] != a[WIDTH-1]);
            end

            ALU_AND: result = a & b;
            ALU_OR : result = a | b;
            ALU_XOR: result = a ^ b;
            ALU_NOT: result = ~a;

            ALU_SLL: result = a << b[2:0];
            ALU_SRL: result = a >> b[2:0];
            ALU_SRA: result = $signed(a) >>> b[2:0];

            ALU_GT : result = (a >  b) ? {{(WIDTH-1){1'b0}}, 1'b1} : '0;
            ALU_EQ : result = (a == b) ? {{(WIDTH-1){1'b0}}, 1'b1} : '0;
            ALU_LT : result = (a <  b) ? {{(WIDTH-1){1'b0}}, 1'b1} : '0;

            default: result = '0;
        endcase
    end

    assign zero     = (result == '0);
    assign negative = result[WIDTH-1];

endmodule
