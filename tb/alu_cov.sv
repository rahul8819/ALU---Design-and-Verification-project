`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// alu_cov.sv : functional coverage for the ALU, bound into every alu instance
//              (SIMULATION ONLY). Used by BOTH the plain testbench and the UVM
//              environment - add it as a simulation source in either run.
//
// The ALU is combinational (no clock), so the covergroup is sampled 0.5 ns after
// any input change, when the outputs have settled. Verified at WIDTH = 8.
// -----------------------------------------------------------------------------
module alu_cov (
  input logic [7:0] a,
  input logic [7:0] b,
  input logic [3:0] op,
  input logic [7:0] result,
  input logic       carry,
  input logic       zero,
  input logic       overflow
);

  covergroup alu_cg with function sample(logic [3:0] o, logic [7:0] x, logic [7:0] y,
                                         logic c, logic z, logic v);
    option.per_instance = 1;

    cp_op     : coverpoint o { bins ops[]    = {[0:11]}; }     // defined opcodes
    cp_unused : coverpoint o { bins unused[] = {[12:15]}; }    // unused opcodes
    cp_addsub : coverpoint o { bins add = {0}; bins sub = {1}; }

    cp_a : coverpoint x { bins zero = {8'h00}; bins one = {8'h01}; bins max_pos = {8'h7F};
                          bins min_neg = {8'h80}; bins all_ones = {8'hFF};
                          bins low = {[8'h02:8'h7E]}; bins high = {[8'h81:8'hFE]}; }
    cp_b : coverpoint y { bins zero = {8'h00}; bins one = {8'h01}; bins max_pos = {8'h7F};
                          bins min_neg = {8'h80}; bins all_ones = {8'hFF};
                          bins low = {[8'h02:8'h7E]}; bins high = {[8'h81:8'hFE]}; }

    cp_c : coverpoint c;
    cp_z : coverpoint z;
    cp_v : coverpoint v;

    x_op_zero      : cross cp_op, cp_z;              // every op gives a zero and a non-zero result
    x_addsub_flags : cross cp_addsub, cp_c, cp_v;    // all carry/overflow combinations for ADD and SUB
    x_op_a_corner  : cross cp_op, cp_a;              // every op with every corner value of operand A
  endgroup

  alu_cg cg = new();

  always @(a or b or op) begin
    #0.5;
    if (!$isunknown({a, b, op, result, carry, zero, overflow}))
      cg.sample(op, a, b, carry, zero, overflow);
  end

  final $display("[ALU_COV] functional coverage = %0.2f %%", cg.get_inst_coverage());
endmodule

// Attach the coverage collector to every alu instance without touching the RTL
bind alu_rtl alu_cov u_alu_cov (.*);
