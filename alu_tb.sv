//============================================================
// File : alu_tb.sv
// Description : Top-Level Self-Checking Testbench
//============================================================

`timescale 1ns/1ps

import alu_pkg::*;

module alu_tb;

    //--------------------------------------------------------
    // Parameters
    //--------------------------------------------------------

    localparam int WIDTH = 8;

    //--------------------------------------------------------
    // DUT Interface Signals
    //--------------------------------------------------------

    opcode_t            opcode;

    logic [WIDTH-1:0]   a;
    logic [WIDTH-1:0]   b;

    logic [WIDTH-1:0]   result;

    logic               carry;
    logic               overflow;
    logic               zero;
    logic               negative;

    //--------------------------------------------------------
    // Verification Components
    //--------------------------------------------------------

    alu_scoreboard sb;
    alu_cov        cov;

    //--------------------------------------------------------
    // DUT
    //--------------------------------------------------------

    alu #(
        .WIDTH(WIDTH)
    ) dut (
        .opcode(opcode),
        .a(a),
        .b(b),
        .result(result),
        .carry(carry),
        .overflow(overflow),
        .zero(zero),
        .negative(negative)
    );

    //--------------------------------------------------------
    // Assertions
    //--------------------------------------------------------

    alu_assertions assertions(
        .opcode(opcode),
        .result(result),
        .carry(carry),
        .overflow(overflow),
        .zero(zero),
        .negative(negative)
    );

    //--------------------------------------------------------
    // Create Objects
    //--------------------------------------------------------

    initial begin

        sb = new();

        cov = new();

    end

    //--------------------------------------------------------
    // Waveform Dump
    //--------------------------------------------------------

    initial begin

        $dumpfile("alu.vcd");

        $dumpvars(0, alu_tb);

    end

    //--------------------------------------------------------
    // Timeout Protection
    //--------------------------------------------------------

    initial begin

        #100000;

        $display("\nERROR : Simulation Timeout");

        $finish;

    end

    //--------------------------------------------------------
    // Apply One Test
    //--------------------------------------------------------

    task automatic apply_test(

        input string test_name,

        input opcode_t op,

        input logic [WIDTH-1:0] x,

        input logic [WIDTH-1:0] y

    );

    begin

        //------------------------------------
        // Drive DUT
        //------------------------------------

        opcode = op;

        a = x;

        b = y;

        //------------------------------------
        // Wait for combinational logic
        //------------------------------------

        #1;

        //------------------------------------
        // Scoreboard Check
        //------------------------------------

        sb.compare(

            test_name,

            opcode,

            a,

            b,

            result,

            carry,

            overflow,

            zero,

            negative

        );

        //------------------------------------
        // Functional Coverage
        //------------------------------------

        cov.sample(

            opcode,

            a,

            b,

            carry,

            overflow,

            zero,

            negative

        );

    end

    endtask

    //--------------------------------------------------------
    // Main Test Sequence
    //--------------------------------------------------------

    initial begin

        $display("");
        $display("========================================");
        $display("      ALU VERIFICATION STARTED");
        $display("========================================");

        //----------------------------------------------------
        // Directed Tests
        //----------------------------------------------------

        $display("");
        $display("Running Directed Tests...");

        apply_test("ADD_1", ALU_ADD, 8'd10, 8'd20);

        apply_test("SUB_1", ALU_SUB, 8'd20, 8'd10);

        apply_test("AND_1", ALU_AND, 8'hF0, 8'h0F);

        apply_test("OR_1", ALU_OR, 8'hF0, 8'h0F);

        apply_test("XOR_1", ALU_XOR, 8'hAA, 8'h55);

        apply_test("NOT_1", ALU_NOT, 8'h55, 8'h00);

        apply_test("SLL_1", ALU_SLL, 8'h01, 8'd3);

        apply_test("SRL_1", ALU_SRL, 8'h80, 8'd3);

        apply_test("SRA_1", ALU_SRA, 8'h80, 8'd3);

        apply_test("GT_1", ALU_GT, 8'd40, 8'd10);

        apply_test("EQ_1", ALU_EQ, 8'd50, 8'd50);

        apply_test("LT_1", ALU_LT, 8'd10, 8'd40);

        //----------------------------------------------------
        // Arithmetic Corner Cases
        //----------------------------------------------------

        $display("");
        $display("Running Arithmetic Corner Cases...");

        // Positive Overflow
        apply_test("ADD_OVERFLOW", ALU_ADD, 8'h7F, 8'h01);

        // Carry Generation
        apply_test("ADD_CARRY", ALU_ADD, 8'hFF, 8'h01);

        // Borrow
        apply_test("SUB_BORROW", ALU_SUB, 8'h00, 8'h01);

        // Signed Overflow
        apply_test("SUB_OVERFLOW", ALU_SUB, 8'h80, 8'h01);

        // Zero Result
        apply_test("ZERO_FLAG", ALU_SUB, 8'd35, 8'd35);

        // Negative Result
        apply_test("NEGATIVE_FLAG", ALU_SUB, 8'd5, 8'd15);

        //----------------------------------------------------
        // Shift Corner Cases
        //----------------------------------------------------

        apply_test("SHIFT_ZERO", ALU_SLL, 8'h55, 8'd0);

        apply_test("SHIFT_SEVEN", ALU_SLL, 8'h01, 8'd7);

        apply_test("SRA_NEG", ALU_SRA, 8'hF0, 8'd2);
        
        //----------------------------------------------------
        // Comparison Corner Cases
        //----------------------------------------------------

        $display("");
        $display("Running Comparison Corner Cases...");

        // Equal values
        apply_test("GT_EQUAL", ALU_GT, 8'd20, 8'd20);
        apply_test("LT_EQUAL", ALU_LT, 8'd20, 8'd20);
        apply_test("EQ_MAX",   ALU_EQ, 8'hFF, 8'hFF);

        // Maximum vs Minimum
        apply_test("GT_MAX", ALU_GT, 8'hFF, 8'h00);
        apply_test("LT_MIN", ALU_LT, 8'h00, 8'hFF);

        //----------------------------------------------------
        // Logical Corner Cases
        //----------------------------------------------------

        $display("");
        $display("Running Logical Corner Cases...");

        apply_test("AND_ZERO", ALU_AND, 8'h00, 8'h00);

        apply_test("AND_ALL1", ALU_AND, 8'hFF, 8'hFF);

        apply_test("OR_ZERO", ALU_OR, 8'h00, 8'h00);

        apply_test("OR_ALL1", ALU_OR, 8'hFF, 8'hFF);

        apply_test("XOR_SELF", ALU_XOR, 8'hAA, 8'hAA);

        apply_test("NOT_ZERO", ALU_NOT, 8'h00, 8'h00);

        apply_test("NOT_ALL1", ALU_NOT, 8'hFF, 8'h00);

        //----------------------------------------------------
        // Boundary Operand Tests
        //----------------------------------------------------

        $display("");
        $display("Running Boundary Tests...");

        apply_test("MIN_MIN", ALU_ADD, 8'h00, 8'h00);

        apply_test("MAX_MAX", ALU_ADD, 8'hFF, 8'hFF);

        apply_test("MAX_POS", ALU_ADD, 8'h7F, 8'h00);

        apply_test("MIN_NEG", ALU_ADD, 8'h80, 8'h00);

        //----------------------------------------------------
        // Random Tests
        //----------------------------------------------------

        $display("");
        $display("Running Random Tests...");

        for (int i = 0; i < 500; i++) begin

            apply_test(

                $sformatf("RAND_%0d", i),

                opcode_t'($urandom_range(0,11)),

                $urandom(),

                $urandom()

            );

        end

        //----------------------------------------------------
        // End of Simulation
        //----------------------------------------------------

        $display("");
        $display("========================================");
        $display("Simulation Completed");
        $display("========================================");

        $display("");

        //----------------------------------------------------
        // Scoreboard Report
        //----------------------------------------------------

        sb.report();

        $display("");

        //----------------------------------------------------
        // Coverage Information
        //----------------------------------------------------

        $display("Functional Coverage = %0.2f %%", cov.cg.get_coverage());

        $display("");

        if (sb.errors == 0)
            $display("********** TEST PASSED **********");
        else
            $display("********** TEST FAILED **********");

        $finish;

    end

endmodule
