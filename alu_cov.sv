//============================================================
// File : alu_cov.sv
//============================================================

import alu_pkg::*;

class alu_cov;

    opcode_t opcode;
    logic carry;
    logic overflow;
    logic zero;
    logic negative;
    logic [WIDTH-1:0] a;
    logic [WIDTH-1:0] b;

    covergroup cg;

        //----------------------------------------------------
        // Opcode Coverage
        //----------------------------------------------------

        cp_opcode : coverpoint opcode
        {
            bins arithmetic[] = {ALU_ADD, ALU_SUB};

            bins logical[] =
            {
                ALU_AND,
                ALU_OR,
                ALU_XOR,
                ALU_NOT
            };

            bins shift[] =
            {
                ALU_SLL,
                ALU_SRL,
                ALU_SRA
            };

            bins compare[] =
            {
                ALU_GT,
                ALU_EQ,
                ALU_LT
            };
        }

        //----------------------------------------------------
        // Flag Coverage
        //----------------------------------------------------

        cp_carry     : coverpoint carry;
        cp_overflow  : coverpoint overflow;
        cp_zero      : coverpoint zero;
        cp_negative  : coverpoint negative;

        //----------------------------------------------------
        // Shift Amount
        //----------------------------------------------------

        cp_shift : coverpoint b[2:0]
        {
            bins shift0 = {0};
            bins shift1 = {1};
            bins shift2 = {2};
            bins shift3 = {3};
            bins shift4 = {4};
            bins shift5 = {5};
            bins shift6 = {6};
            bins shift7 = {7};
        }

        //----------------------------------------------------
        // Corner Operand Values
        //----------------------------------------------------

        cp_operand_a : coverpoint a
        {
            bins zero    = {8'h00};
            bins one     = {8'h01};
            bins max_pos = {8'h7F};
            bins min_neg = {8'h80};
            bins max     = {8'hFF};
        }

        cp_operand_b : coverpoint b
        {
            bins zero    = {8'h00};
            bins one     = {8'h01};
            bins max_pos = {8'h7F};
            bins min_neg = {8'h80};
            bins max     = {8'hFF};
        }

        //----------------------------------------------------
        // Cross Coverage
        //----------------------------------------------------

        cross cp_opcode, cp_overflow;

        cross cp_opcode, cp_carry;

        cross cp_opcode, cp_zero;

        cross cp_opcode, cp_negative;

    endgroup

    function new();
        cg = new();
    endfunction

    function void sample(
        opcode_t op,
        logic [WIDTH-1:0] x,
        logic [WIDTH-1:0] y,
        logic c,
        logic ov,
        logic z,
        logic n
    );

        opcode    = op;
        a         = x;
        b         = y;
        carry     = c;
        overflow  = ov;
        zero      = z;
        negative  = n;

        cg.sample();

    endfunction

endclass
