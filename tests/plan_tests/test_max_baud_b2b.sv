//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_max_baud_b2b.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_MAX_BAUD_B2B_SV
`define __TEST_MAX_BAUD_B2B_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_max_baud_b2b extends base_test;
    `uvm_component_utils(test_max_baud_b2b)

    function new(string name = "test_max_baud_b2b", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(921600);
                    run_dual_burst(250, 250, 20ns, 20ns, 'h10, 'h90);
                    #2ms;
                end
                begin
                    #1s;
                    `uvm_fatal(get_full_name(), "Planned test timed out after 1s")
                end
            join_any
            disable fork;
        phase.drop_objection(this);
    endtask:main_phase
endclass:test_max_baud_b2b

`endif
