//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_buffer_full.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_BUFFER_FULL_SV
`define __TEST_BUFFER_FULL_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_buffer_full extends base_test;
    `uvm_component_utils(test_buffer_full)

    function new(string name = "test_buffer_full", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);

                    set_receiver_busy(1, 1'b1);
                    fork
                        run_burst(0, 10, 20ns, 'h50, 1, 8);
                        begin
                            #3ms;
                            set_receiver_busy(1, 1'b0);
                        end
                    join
                    #3ms;

                    set_receiver_busy(0, 1'b1);
                    fork
                        run_burst(1, 10, 20ns, 'hd0, 1, 8);
                        begin
                            #3ms;
                            set_receiver_busy(0, 1'b0);
                        end
                    join
                    #3ms;
                end
                begin
                    #1s;
                    `uvm_fatal(get_full_name(), "Planned test timed out after 1s")
                end
            join_any
            disable fork;
        phase.drop_objection(this);
    endtask:main_phase
endclass:test_buffer_full

`endif
