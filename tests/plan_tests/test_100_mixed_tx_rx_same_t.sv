//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : test_100_mixed_tx_rx_same_t.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------

`ifndef __TEST_100_MIXED_TX_RX_SAME_T_SV
`define __TEST_100_MIXED_TX_RX_SAME_T_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class test_100_mixed_tx_rx_same_t extends base_test;
    `uvm_component_utils(test_100_mixed_tx_rx_same_t)

    function new(string name = "test_100_mixed_tx_rx_same_t", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

    virtual task main_phase(uvm_phase phase);
        phase.raise_objection(this);
            fork
                begin
                    set_baud_all(9600);
                    run_dual_burst(100, 100, 20ns, 20ns, 'h20, 'ha0);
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
endclass:test_100_mixed_tx_rx_same_t

`endif
