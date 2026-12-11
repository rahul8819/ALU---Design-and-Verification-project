`timescale 1ns/1ps
`include "uvm_macros.svh"
// -----------------------------------------------------------------------------
// alu_uvm_pkg.sv : complete UVM environment for the ALU
//   item -> sequences -> sequencer -> driver -> (DUT) -> monitor -> scoreboard
//   (functional coverage is in tb/alu_cov.sv, bound into the DUT)
// -----------------------------------------------------------------------------
package alu_uvm_pkg;
  import uvm_pkg::*;
  import alu_pkg::*;

  // ---------------------------------------------------------------- item
  class alu_item extends uvm_sequence_item;
    rand logic [7:0] a, b;
    rand logic [3:0] op;
    // observed by the monitor
    logic [7:0] result;
    logic       carry, zero, overflow;

    // mostly defined opcodes, occasionally the unused ones (12-15) to check they return 0
    constraint c_op { op dist {[4'd0:4'd11] :/ 95, [4'd12:4'd15] :/ 5}; }
    // bias operands toward corner values (0x00 / 0xFF) but still cover the middle
    constraint c_a  { a dist {8'h00 := 6, 8'hFF := 6, 8'h7F := 3, 8'h80 := 3, [8'h01:8'hFE] :/ 82}; }
    constraint c_b  { b dist {8'h00 := 6, 8'hFF := 6, 8'h7F := 3, 8'h80 := 3, [8'h01:8'hFE] :/ 82}; }

    `uvm_object_utils(alu_item)

    function new(string name = "alu_item");
      super.new(name);
    endfunction

    function string convert2string();
      return $sformatf("op=%0d a=0x%02h b=0x%02h -> y=0x%02h c=%b z=%b v=%b",
                       op, a, b, result, carry, zero, overflow);
    endfunction
  endclass

  // ---------------------------------------------------------- sequences
  class alu_directed_seq extends uvm_sequence #(alu_item);
    `uvm_object_utils(alu_directed_seq)
    function new(string name = "alu_directed_seq");
      super.new(name);
    endfunction

    task body();
      logic [7:0] corners[] = '{8'h00, 8'h01, 8'h7F, 8'h80, 8'hFF, 8'h55, 8'hAA};
      alu_item it;
      for (int o = 0; o < 12; o++)
        foreach (corners[i]) foreach (corners[j]) begin
          it = alu_item::type_id::create("it");
          start_item(it);
          it.a  = corners[i];
          it.b  = corners[j];
          it.op = 4'(o);
          finish_item(it);
        end
    endtask
  endclass

  class alu_rand_seq extends uvm_sequence #(alu_item);
    int unsigned num_items = 2000;
    `uvm_object_utils(alu_rand_seq)
    function new(string name = "alu_rand_seq");
      super.new(name);
    endfunction

    task body();
      alu_item it;
      repeat (num_items) begin
        it = alu_item::type_id::create("it");
        start_item(it);
        if (!it.randomize()) `uvm_fatal("RAND", "randomization failed")
        finish_item(it);
      end
    endtask
  endclass

  // ------------------------------------------------------------- driver
  class alu_driver extends uvm_driver #(alu_item);
    `uvm_component_utils(alu_driver)
    virtual alu_if vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
        `uvm_fatal("NOVIF", "virtual interface not set for driver")
    endfunction

    task run_phase(uvm_phase phase);
      @(vif.drv_cb);                       // align to a clock edge first
      forever begin
        seq_item_port.get_next_item(req);
        vif.drv_cb.a     <= req.a;
        vif.drv_cb.b     <= req.b;
        vif.drv_cb.op    <= req.op;
        vif.drv_cb.valid <= 1'b1;
        @(vif.drv_cb);                     // DUT inputs are held for one full cycle
        vif.drv_cb.valid <= 1'b0;          // overwritten if another item follows
        seq_item_port.item_done();
      end
    endtask
  endclass

  // ------------------------------------------------------------ monitor
  class alu_monitor extends uvm_monitor;
    `uvm_component_utils(alu_monitor)
    virtual alu_if vif;
    uvm_analysis_port #(alu_item) ap;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      ap = new("ap", this);
      if (!uvm_config_db #(virtual alu_if)::get(this, "", "vif", vif))
        `uvm_fatal("NOVIF", "virtual interface not set for monitor")
    endfunction

    task run_phase(uvm_phase phase);
      alu_item it;
      forever begin
        @(vif.mon_cb);
        if (vif.mon_cb.valid === 1'b1) begin
          it = alu_item::type_id::create("mon_item");
          it.a        = vif.mon_cb.a;
          it.b        = vif.mon_cb.b;
          it.op       = vif.mon_cb.op;
          it.result   = vif.mon_cb.result;
          it.carry    = vif.mon_cb.carry;
          it.zero     = vif.mon_cb.zero;
          it.overflow = vif.mon_cb.overflow;
          `uvm_info("MON", it.convert2string(), UVM_HIGH)
          ap.write(it);
        end
      end
    endtask
  endclass

  // --------------------------------------------------------- scoreboard
  class alu_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(alu_scoreboard)
    uvm_analysis_imp #(alu_item, alu_scoreboard) imp;
    int unsigned pass_cnt = 0;
    int unsigned fail_cnt = 0;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      imp = new("imp", this);
    endfunction

    function void write(alu_item t);
      alu_exp_t e;
      e = alu_ref(t.a, t.b, t.op);
      if ({t.result, t.carry, t.zero, t.overflow} === e) begin
        pass_cnt++;
      end else begin
        fail_cnt++;
        if (fail_cnt <= 10)      // only the first 10 mismatches are printed
          `uvm_error("SCB", $sformatf("MISMATCH %s | expected y=0x%02h c=%b z=%b v=%b",
                                      t.convert2string(), e.y, e.c, e.z, e.v))
      end
    endfunction

    function void report_phase(uvm_phase phase);
      `uvm_info("SCB", $sformatf("compared=%0d  passed=%0d  failed=%0d",
                                 pass_cnt + fail_cnt, pass_cnt, fail_cnt), UVM_NONE)
      if (fail_cnt == 0 && pass_cnt > 0)
        `uvm_info("SCB", "*** ALU TEST PASSED ***", UVM_NONE)
      else
        `uvm_error("SCB", "*** ALU TEST FAILED ***")
    endfunction
  endclass

  // -------------------------------------------------------------- agent
  class alu_agent extends uvm_agent;
    `uvm_component_utils(alu_agent)
    alu_driver                  drv;
    alu_monitor                 mon;
    uvm_sequencer #(alu_item)   sqr;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      drv = alu_driver::type_id::create("drv", this);
      mon = alu_monitor::type_id::create("mon", this);
      sqr = uvm_sequencer #(alu_item)::type_id::create("sqr", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      drv.seq_item_port.connect(sqr.seq_item_export);
    endfunction
  endclass

  // ---------------------------------------------------------------- env
  class alu_env extends uvm_env;
    `uvm_component_utils(alu_env)
    alu_agent      agent;
    alu_scoreboard scb;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      agent = alu_agent::type_id::create("agent", this);
      scb   = alu_scoreboard::type_id::create("scb", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      agent.mon.ap.connect(scb.imp);
    endfunction
  endclass

  // -------------------------------------------------------------- tests
  class alu_base_test extends uvm_test;
    `uvm_component_utils(alu_base_test)
    alu_env env;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      env = alu_env::type_id::create("env", this);
    endfunction
  endclass

  class alu_directed_test extends alu_base_test;
    `uvm_component_utils(alu_directed_test)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
      alu_directed_seq seq = alu_directed_seq::type_id::create("seq");
      phase.raise_objection(this);
      seq.start(env.agent.sqr);
      #100ns;                              // let the monitor drain
      phase.drop_objection(this);
    endtask
  endclass

  class alu_rand_test extends alu_base_test;
    `uvm_component_utils(alu_rand_test)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
      alu_directed_seq dseq = alu_directed_seq::type_id::create("dseq");
      alu_rand_seq     rseq = alu_rand_seq::type_id::create("rseq");
      phase.raise_objection(this);
      dseq.start(env.agent.sqr);
      rseq.num_items = 3000;
      rseq.start(env.agent.sqr);
      #100ns;
      phase.drop_objection(this);
    endtask
  endclass

endpackage
