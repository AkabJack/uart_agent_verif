//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_multiple_baud_change.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_MULTIPLE_BAUD_CHANGE_SV
`define __TEST_MULTIPLE_BAUD_CHANGE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_multiple_baud_change extends base_test;
    `uvm_component_utils(test_multiple_baud_change)

    function new(string name = "test_multiple_baud_change", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        int baud_list[$] = '{9600, 38400, 115200, 230400, 460800, 921600};

        phase.raise_objection(this);
            fork
                begin
                    foreach (baud_list[i]) begin
                        set_baud_all(baud_list[i]);
                        run_dual_burst(5, 5, 20ns, 120us, ('h10 + i), ('h90 + i));
                        #2ms;
                    end
                end
                begin
                    #1s;
                    `uvm_fatal(get_full_name(), "Planned test timed out after 1s")
                end
            join_any
            disable fork;
        phase.drop_objection(this);
    endtask:main_phase
endclass:test_multiple_baud_change

`endif
