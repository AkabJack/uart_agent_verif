//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_10_combi_tx_rx.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_10_COMBI_TX_RX_SV
`define __TEST_10_COMBI_TX_RX_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_10_combi_tx_rx extends base_test;
    `uvm_component_utils(test_10_combi_tx_rx)

    function new(string name = "test_10_combi_tx_rx", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);
                    run_burst(0, 10, 20ns, 'h10, 1, 8);
                    run_burst(1, 10, 20ns, 'h80, 1, 8);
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
endclass:test_10_combi_tx_rx

`endif
