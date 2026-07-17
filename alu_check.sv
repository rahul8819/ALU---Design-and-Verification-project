//============================================================
// File : alu_check.sv
//============================================================

module alu_assertions(

    input opcode_t opcode,

    input logic [WIDTH-1:0] result,

    input logic zero,

    input logic carry,

    input logic overflow,

    input logic negative

);

    always_comb begin

        assert(zero == (result==0));

        assert(negative == result[WIDTH-1]);

        if(opcode inside {ALU_AND,ALU_OR,ALU_XOR,ALU_NOT})
        begin
            assert(carry==0);
            assert(overflow==0);
        end

        if(opcode inside {ALU_GT,ALU_EQ,ALU_LT})
            assert(result inside {8'h00,8'h01});

    end

endmodule
