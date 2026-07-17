//============================================================
// File : alu_scoreboard.sv
// Description : Scoreboard for ALU Verification
//============================================================

import alu_pkg::*;

class alu_scoreboard;

    //--------------------------------------------------------
    // Statistics
    //--------------------------------------------------------

    int total_checks;
    int total_errors;

    //--------------------------------------------------------
    // Constructor
    //--------------------------------------------------------

    function new();

        total_checks = 0;
        total_errors = 0;

    endfunction

    //--------------------------------------------------------
    // Compare Task
    //--------------------------------------------------------

    task automatic compare(

        input string test_name,

        input opcode_t opcode,

        input logic [WIDTH-1:0] a,
        input logic [WIDTH-1:0] b,

        input logic [WIDTH-1:0] result,
        input logic carry,
        input logic overflow,
        input logic zero,
        input logic negative

    );

        alu_result_t expected;

        //----------------------------------------------

        expected = predict(opcode,a,b);

        total_checks++;

        //----------------------------------------------

        if(

            result     !== expected.result ||
            carry      !== expected.carry ||
            overflow   !== expected.overflow ||
            zero       !== expected.zero ||
            negative   !== expected.negative

        )

        begin

            total_errors++;

            $display("\n==========================================");

            $display("TEST FAILED : %s",test_name);

            $display("------------------------------------------");

            $display("Opcode : %s",opcode.name());

            $display("A      : %0d (0x%0h)",a,a);

            $display("B      : %0d (0x%0h)",b,b);

            $display("------------------------------------------");

            $display("RESULT");

            $display("Expected : %0d (%b)",
                     expected.result,
                     expected.result);

            $display("Actual   : %0d (%b)",
                     result,
                     result);

            $display("------------------------------------------");

            $display("Carry      : DUT=%0b EXP=%0b",
                        carry,
                        expected.carry);

            $display("Overflow   : DUT=%0b EXP=%0b",
                        overflow,
                        expected.overflow);

            $display("Zero       : DUT=%0b EXP=%0b",
                        zero,
                        expected.zero);

            $display("Negative   : DUT=%0b EXP=%0b",
                        negative,
                        expected.negative);

            $display("==========================================");

        end

        else

        begin

            $display("[PASS] %s",test_name);

        end

    endtask

    //--------------------------------------------------------
    // Final Report
    //--------------------------------------------------------

    function void report();

        $display("\n==========================================");

        $display("Verification Summary");

        $display("------------------------------------------");

        $display("Checks : %0d",total_checks);

        $display("Errors : %0d",total_errors);

        if(total_errors==0)

            $display("STATUS : PASS");

        else

            $display("STATUS : FAIL");

        $display("==========================================");

    endfunction

endclass
