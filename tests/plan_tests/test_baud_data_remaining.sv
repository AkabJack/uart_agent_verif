//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_baud_data_remaining.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 06.06.2026
//------------------------------------------------------------------------------

`ifndef __TEST_BAUD_DATA_REMAINING_SV
`define __TEST_BAUD_DATA_REMAINING_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_baud_data_remaining extends base_test;
    `uvm_component_utils(test_baud_data_remaining)

    function new(string name = "test_baud_data_remaining", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    // Close the remaining cp_baud x cp_data bins with direct
                    // values at the uncovered baud points.
                    set_baud_all(19200);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 200us, 8'hFF);
                    #2ms;

                    set_baud_all(38400);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 120us, 8'hFF);
                    run_burst(0, 1, 240us, 8'h41);
                    #2ms;

                    set_baud_all(57600);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 90us, 8'hFF);
                    run_burst(0, 1, 180us, 8'h41);
                    #2ms;

                    set_baud_all(115200);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 50us, 8'hFF);
                    #2ms;

                    set_baud_all(230400);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 30us, 8'hFF);
                    run_burst(0, 1, 60us, 8'h41);
                    #2ms;

                    set_baud_all(460800);
                    run_burst(0, 1, 20ns, 8'h00);
                    run_burst(1, 1, 20us, 8'hFF);
                    run_burst(0, 1, 40us, 8'h41);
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
endclass:test_baud_data_remaining

`endif
