`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_tb.sv : self-checking directed + exhaustive + random testbench (no UVM)
//   Coverage lives in alu_cov.sv, assertions in alu_sva.sv (both bound into the DUT).
// -----------------------------------------------------------------------------
module alu_tb;
  import alu_pkg::*;

  logic [7:0] a, b;
  logic [3:0] op;
  logic [7:0] result;
  logic       carry, zero, overflow;

  alu_rtl #(.WIDTH(8)) dut (.*);

  int errors = 0;
  int checks = 0;
  int bug    = 0;     // error injection select (+BUG=n); 0 = correct design


  task automatic check(input logic [7:0] ta, input logic [7:0] tb, input logic [3:0] top);
    alu_exp_t e;
    a = ta; b = tb; op = top;
    #1;
    e = alu_ref(ta, tb, top);
    checks++;
    if ({result, carry, zero, overflow} !== e) begin
      errors++;
      if (errors <= 20)
        $error("op=%0d a=0x%02h b=0x%02h | DUT y=0x%02h c=%b z=%b v=%b | EXP y=0x%02h c=%b z=%b v=%b",
               top, ta, tb, result, carry, zero, overflow, e.y, e.c, e.z, e.v);
    end
  endtask

  initial begin
    void'($value$plusargs("BUG=%d", bug));
    if (bug != 0) $display("[ALU_TB] *** ERROR INJECTION ACTIVE: BUG=%0d - failures are EXPECTED ***", bug);

    // 1) Directed corner cases
    $display("[ALU_TB] directed corner cases");
    check(8'hFF, 8'h01, OP_ADD);   // carry, zero
    check(8'h7F, 8'h01, OP_ADD);   // signed overflow
    check(8'h80, 8'h80, OP_ADD);   // carry + overflow + zero
    check(8'h00, 8'h01, OP_SUB);   // borrow
    check(8'h80, 8'h01, OP_SUB);   // signed overflow
    check(8'h55, 8'h55, OP_SUB);   // zero
    check(8'h80, 8'h02, OP_SRA);   // sign extension
    check(8'h80, 8'h02, OP_SRL);
    check(8'h01, 8'h07, OP_SLL);
    check(8'hAA, 8'h00, OP_NOT);
    check(8'h12, 8'h12, OP_EQ);
    check(8'h01, 8'hFF, OP_LT);
    check(8'hFF, 8'h01, OP_GT);

    // 2) Exhaustive: every opcode (0..15, incl. unused) x all 65,536 operand pairs
    $display("[ALU_TB] exhaustive sweep (16 ops x 65536 pairs)");
    for (int o = 0; o < 16; o++)
      for (int x = 0; x < 256; x++)
        for (int y = 0; y < 256; y++)
          check(x[7:0], y[7:0], o[3:0]);

    // 3) Random
    $display("[ALU_TB] random");
    repeat (5000) check($urandom_range(255,0), $urandom_range(255,0), $urandom_range(11,0));

    $display("--------------------------------------------------");
    $display("[ALU_TB] checks=%0d errors=%0d", checks, errors);
    if (bug == 0)
      $display("[ALU_TB] ==> %s", (errors == 0) ? "TEST PASSED" : "TEST FAILED");
    else
      $display("[ALU_TB] ==> %s", (errors != 0) ? $sformatf("BUG %0d DETECTED (testbench caught the injected bug)", bug)
                                                : $sformatf("BUG %0d ESCAPED (testbench MISSED the injected bug)", bug));
    $display("--------------------------------------------------");
    $finish;
  end
endmodule
