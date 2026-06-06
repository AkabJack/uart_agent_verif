//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_baud_change_rst_f.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_BAUD_CHANGE_RST_F_SV
`define __TEST_BAUD_CHANGE_RST_F_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_baud_change_rst_f extends base_test;
    `uvm_component_utils(test_baud_change_rst_f)

    function new(string name = "test_baud_change_rst_f", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);
                    run_dual_burst(6, 6, 20ns, 250us, 'h30, 'hb0);
                    #1ms;

                    set_baud_all(115200);
                    fork
                        run_dual_burst(20, 20, 20ns, 40us, 'h50, 'hd0);
                        begin
                            #800us;
                            pulse_reset(300ns);
                        end
                    join
                    #2ms;
                    run_dual_burst(4, 4, 20ns, 20ns, 'h05, 'h85);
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
endclass:test_baud_change_rst_f

`endif
