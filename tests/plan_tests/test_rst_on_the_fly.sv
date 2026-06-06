//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_rst_on_the_fly.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_RST_ON_THE_FLY_SV
`define __TEST_RST_ON_THE_FLY_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_rst_on_the_fly extends base_test;
    `uvm_component_utils(test_rst_on_the_fly)

    function new(string name = "test_rst_on_the_fly", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);

                    fork
                        run_burst(0, 20, 20ns, 'h10, 1, 8);
                        begin
                            #1500us;
                            pulse_reset(300ns);
                        end
                    join

                    #2ms;
                    run_dual_burst(2, 2, 20ns, 20ns, 'h60, 'he0);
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
endclass:test_rst_on_the_fly

`endif
