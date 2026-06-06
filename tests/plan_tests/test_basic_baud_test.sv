//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_basic_baud_test.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_BASIC_BAUD_TEST_SV
`define __TEST_BASIC_BAUD_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_basic_baud_test extends base_test;
    `uvm_component_utils(test_basic_baud_test)

    function new(string name = "test_basic_baud_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        int baud_list[$] = '{9600, 19200, 38400, 57600, 115200, 230400, 460800, 921600};

        phase.raise_objection(this);
            fork
                begin
                    foreach (baud_list[i]) begin
                        set_baud_all(baud_list[i]);
                        run_dual_burst(2, 2, 20ns, 250us, ('h10 + i), ('h80 + i));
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
endclass:test_basic_baud_test

`endif
