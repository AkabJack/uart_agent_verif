//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : virtual_sequences.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 29.12.2025
//------------------------------------------------------------------------------
// Description     : Sequences for starting the other sequences for each driver
//------------------------------------------------------------------------------
// Changes         :
// 29.12.2025 (NCA): Initial commit
//------------------------------------------------------------------------------

`ifndef __VIRTUAL_SEQUECES_SV
`define __VIRTUAL_SEQUECES_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class v_seq_basic_uart_trans extends v_sequence_base;
    rand int unsigned agent_id;
    constraint agent_id_c {agent_id inside {0,1};}

    `uvm_object_utils(v_seq_basic_uart_trans)

    function new(string name = "v_seq_basic_uart_trans");
        super.new(name);
    endfunction:new

    virtual task body();
        seq_send_data uart_seq_data = seq_send_data::type_id::create("uart_seq_data");
        super.body();

        `uvm_info(get_full_name(), $sformatf("Executing a UART Transaction on agent %0d", agent_id), UVM_LOW)
        
        if(agent_id == 0) uart_seq_data.start(p_sequencer.u_seq_0);
        else              uart_seq_data.start(p_sequencer.u_seq_1);

        `uvm_info(get_full_name(), "Ending UART Transaction", UVM_LOW)
        
    endtask:body
endclass:v_seq_basic_uart_trans

`endif
