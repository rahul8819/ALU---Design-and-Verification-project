`timescale 1ns/1ps
`include "uvm_macros.svh"
// -----------------------------------------------------------------------------
// alu_uvm_top.sv : UVM top-level (clock, interface, DUT, run_test)
//   Default test = alu_rand_test. Override with:  -testplusarg UVM_TESTNAME=alu_directed_test
// -----------------------------------------------------------------------------
module alu_uvm_top;
  import uvm_pkg::*;
  import alu_uvm_pkg::*;

  logic clk = 1'b0;
  always #5 clk = ~clk;

  alu_if aif (clk);

  alu_rtl #(.WIDTH(8)) dut (
    .a        (aif.a),
    .b        (aif.b),
    .op       (aif.op),
    .result   (aif.result),
    .carry    (aif.carry),
    .zero     (aif.zero),
    .overflow (aif.overflow)
  );

  initial begin
    uvm_config_db #(virtual alu_if)::set(null, "*", "vif", aif);
    run_test("alu_rand_test");
  end
endmodule
