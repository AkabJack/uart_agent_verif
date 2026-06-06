//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_mixed_rst_f.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_MIXED_RST_F_SV
`define __TEST_MIXED_RST_F_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_mixed_rst_f extends base_test;
    `uvm_component_utils(test_mixed_rst_f)

    function new(string name = "test_mixed_rst_f", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);

                    fork
                        run_dual_burst(40, 40, 20ns, 350us, 'h15, 'h95);
                        begin
                            #2500us;
                            pulse_reset(300ns);
                        end
                    join

                    #2ms;
                    run_dual_burst(4, 4, 20ns, 120us, 'h70, 'hf0);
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
endclass:test_mixed_rst_f

`endif
