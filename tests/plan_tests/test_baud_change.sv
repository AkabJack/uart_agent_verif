//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_baud_change.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_BAUD_CHANGE_SV
`define __TEST_BAUD_CHANGE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_baud_change extends base_test;
    `uvm_component_utils(test_baud_change)

    function new(string name = "test_baud_change", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);
                    run_dual_burst(10, 10, 20ns, 250us, 'h10, 'h80);
                    #1ms;

                    set_baud_all(19200);
                    run_dual_burst(10, 10, 20ns, 150us, 'h40, 'hc0);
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
endclass:test_baud_change

`endif
