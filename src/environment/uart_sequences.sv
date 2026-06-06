//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : uart_sequences.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 08.12.2025
//------------------------------------------------------------------------------
// Description     : Sequence library for the uart agent
//------------------------------------------------------------------------------
// Changes         :
// 08.12.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __UART_SEQUENCES_SV
`define __UART_SEQUENCES_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
//-----------------------<  Base Sequence Class  >------------------------------

class uart_base_sequence extends uvm_sequence;

    `uvm_object_utils(uart_base_sequence)
    `uvm_declare_p_sequencer(virtual_sequencer)
    
    function new(string name = "uart_base_sequence");
        super.new(name);
    endfunction: new

    virtual task body();
        `uvm_info(get_full_name(), "Base class for uart sequence", UVM_LOW)
    endtask:body

endclass:uart_base_sequence

class seq_send_data extends uvm_sequence #(uart_transfer);
    rand uart_transfer t;

    `uvm_object_utils(seq_send_data)
    `uvm_declare_p_sequencer(uart_sequencer)

    function new(string name = "seq_send_data");
        super.new(name);
    endfunction:new

    virtual task body();
        `uvm_info(get_full_name(), "Executing an UART transfer", UVM_LOW)
        `uvm_create(t)
        assert(t.randomize() with {
            data == 'h55;//0101_0101 constraint randomization debug
            width == 8;
            direction == 0;
        });
        `uvm_send(t)
    endtask:body
endclass:seq_send_data

class seq_send_burst extends uvm_sequence #(uart_transfer);
    int unsigned num_transactions;
    bit [31:0]   start_data;
    bit [31:0]   data_stride;
    int unsigned transfer_width;

    `uvm_object_utils(seq_send_burst)
    `uvm_declare_p_sequencer(uart_sequencer)

    function new(string name = "seq_send_burst");
        super.new(name);
        num_transactions = 1;
        start_data       = 'h55;
        data_stride      = 1;
        transfer_width   = 8;
    endfunction:new

    virtual task body();
        uart_transfer tx_item;

        `uvm_info(get_full_name(),
            $sformatf("Executing a burst of %0d UART transfers starting from 0x%0h",
                num_transactions, start_data[7:0]),
            UVM_LOW)

        for (int unsigned i = 0; i < num_transactions; i++) begin
            `uvm_create(tx_item)
            tx_item.data      = (start_data + (i * data_stride)) & 32'h000000ff;
            tx_item.width     = transfer_width;
            tx_item.direction = 0;
            `uvm_send(tx_item)
        end
    endtask:body
endclass:seq_send_burst

`endif
