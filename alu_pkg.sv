//============================================================
// File : alu_pkg.sv
// Description : Common definitions used by DUT and Testbench
//============================================================

package alu_pkg;

    //--------------------------------------------------------
    // Default ALU Width
    //--------------------------------------------------------
    parameter int WIDTH = 8;

    //--------------------------------------------------------
    // ALU Opcodes
    //--------------------------------------------------------

    typedef enum logic [3:0]
    {
        ALU_ADD = 4'b0000,
        ALU_SUB = 4'b0001,
        ALU_AND = 4'b0010,
        ALU_OR  = 4'b0011,
        ALU_XOR = 4'b0100,
        ALU_NOT = 4'b0101,
        ALU_SLL = 4'b0110,
        ALU_SRL = 4'b0111,
        ALU_SRA = 4'b1000,
        ALU_GT  = 4'b1001,
        ALU_EQ  = 4'b1010,
        ALU_LT  = 4'b1011

    } opcode_t;

    //--------------------------------------------------------
    // Expected Output Structure
    //--------------------------------------------------------

    typedef struct
    {
        logic [WIDTH-1:0] result;

        logic carry;

        logic overflow;

        logic zero;

        logic negative;

    } alu_result_t;

endpackage
