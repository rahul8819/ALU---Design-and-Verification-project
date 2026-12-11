`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_if.sv : interface between UVM testbench and the ALU
//   'valid' is a testbench-only qualifier (the ALU is combinational and has no
//   valid pin); the monitor uses it to know when a transaction was applied.
// -----------------------------------------------------------------------------
interface alu_if (input logic clk);
  logic [7:0] a, b;
  logic [3:0] op;
  logic       valid;
  logic [7:0] result;
  logic       carry, zero, overflow;

  initial begin
    a = '0; b = '0; op = '0; valid = 1'b0;
  end

  clocking drv_cb @(posedge clk);
    default input #1step output #1;
    output a, b, op, valid;
  endclocking

  clocking mon_cb @(posedge clk);
    default input #1step;
    input a, b, op, valid, result, carry, zero, overflow;
  endclocking
endinterface
