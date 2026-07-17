//============================================================
// File : alu_ref_model.sv
// Description : Golden Reference Model for ALU
//============================================================

import alu_pkg::*;

module alu_ref_model;

    //--------------------------------------------------------
    // Reference Model Function
    //--------------------------------------------------------

    function automatic alu_result_t predict
    (
        input opcode_t             opcode,
        input logic [WIDTH-1:0]    a,
        input logic [WIDTH-1:0]    b
    );

        alu_result_t exp;

        logic [WIDTH:0] ext;
 
        //---------------------------------------------
        // Default Values
        //---------------------------------------------

        exp = '{default:'0};
        ext = '0;

        //---------------------------------------------
        // Operation
        //---------------------------------------------

        case(opcode)

            //-----------------------------------------
            // ADD
            //-----------------------------------------

            ALU_ADD:
            begin

                ext = {1'b0,a}+{1'b0,b};

                exp.result = ext[WIDTH-1:0];

                exp.carry = ext[WIDTH];

                exp.overflow =
                    (a[WIDTH-1]==b[WIDTH-1]) &&
                    (exp.result[WIDTH-1]!=a[WIDTH-1]);

            end

            //-----------------------------------------
            // SUB
            //-----------------------------------------

            ALU_SUB:
            begin

                ext = {1'b0,a}-{1'b0,b};

                exp.result = ext[WIDTH-1:0];

                exp.carry = ext[WIDTH];

                exp.overflow =
                    (a[WIDTH-1]!=b[WIDTH-1]) &&
                    (exp.result[WIDTH-1]!=a[WIDTH-1]);

            end

            //-----------------------------------------
            // Logical
            //-----------------------------------------

            ALU_AND:
                exp.result = a & b;

            ALU_OR:
                exp.result = a | b;

            ALU_XOR:
                exp.result = a ^ b;

            ALU_NOT:
                exp.result = ~a;

            //-----------------------------------------
            // Shift
            //-----------------------------------------

            ALU_SLL:
                exp.result = a << b[2:0];

            ALU_SRL:
                exp.result = a >> b[2:0];

            ALU_SRA:
                exp.result = $signed(a) >>> b[2:0];

            //-----------------------------------------
            // Comparison
            //-----------------------------------------

            ALU_GT:
                exp.result = (a>b);

            ALU_EQ:
                exp.result = (a==b);

            ALU_LT:
                exp.result = (a<b);

            //-----------------------------------------

            default:

                exp.result='0;

        endcase

        //---------------------------------------------
        // Flags
        //---------------------------------------------

        exp.zero = (exp.result==0);

        exp.negative = exp.result[WIDTH-1];

        return exp;

    endfunction

endmodule
