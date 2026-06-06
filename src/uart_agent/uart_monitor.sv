//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : uart_monitor.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 06.12.2025
//------------------------------------------------------------------------------
// Description     : Uart monitor for reading the uart lines
//------------------------------------------------------------------------------
// Changes         :
// 06.12.2025 (NCA): Initial commit
// 11.02.2026 (NCA): Added functionaliy for capturing packets
//------------------------------------------------------------------------------

`ifndef __UART_MONITOR_SV
`define __UART_MONITOR_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class uart_monitor extends uvm_monitor;
    `uvm_component_utils(uart_monitor)

    virtual uart_intrf v_intrf;
    protected uart_transfer transaction;
    uvm_analysis_port #(uart_transfer) tx_ap;
    uvm_analysis_port #(uart_transfer) rx_ap;
    int baud_rate;
    time baud_half_period;
    bit internal_clk_gen;
    bit [7:0] data_tx;
    bit [7:0] data_rx;

    covergroup uart_basic_cg with function sample(bit [7:0] sampled_data, int width, int direction, int baud);
        option.per_instance = 1;

        cp_data: coverpoint sampled_data {
            bins zero = {8'h00};
            bins all_ones = {8'hFF};
            bins low_range = {[8'h01:8'h1F]};
            bins ascii_range = {[8'h20:8'h7F]};
            bins high_range = {[8'h80:8'hFE]};
        }

        cp_width: coverpoint width {
            bins byte_width = {8};
            illegal_bins unsupported_width = default;
        }

        cp_direction: coverpoint direction {
            bins tx = {0};
            bins rx = {1};
        }

        cp_baud: coverpoint baud {
            bins b9600   = {9600};
            bins b19200  = {19200};
            bins b38400  = {38400};
            bins b57600  = {57600};
            bins b115200 = {115200};
            bins b230400 = {230400};
            bins b460800 = {460800};
            bins b921600 = {921600};
            bins other   = default;
        }

        cross_direction_width: cross cp_direction, cp_width;
        cross_direction_baud:  cross cp_direction, cp_baud;
        cross_direction_data:  cross cp_direction, cp_data;
        cross_baud_data:       cross cp_baud, cp_data;
    endgroup:uart_basic_cg

    function new (string name, uvm_component parent);
        super.new(name, parent);
        tx_ap = new("tx_ap", this);
        rx_ap = new("rx_ap", this);
        uart_basic_cg = new();
    endfunction:new
    
    extern function void build_phase(uvm_phase phase);
    extern function void report_phase(uvm_phase phase);
    extern task          reset_phase(uvm_phase phase);
    extern task          run_phase(uvm_phase phase);
    extern task          data_sample(bit tx_or_rx);
    extern task          generate_internal_clk_signal();
endclass:uart_monitor

function void uart_monitor::build_phase(uvm_phase phase);
    super.build_phase(phase);
    data_tx = 0;
    data_rx = 0;
    //check for virtual interface
    if(!uvm_config_db#(virtual uart_intrf)::get(this, "", "v_intrf", v_intrf))begin
        `uvm_fatal(get_type_name(), {"Virtual interface bust be set for:", get_full_name(), ".v_intrf"})
    end
    if(!uvm_config_db#(int)::get(this, "", "baud_rate", baud_rate))begin
       `uvm_info(get_full_name(), "Setting the default Baud Rate value of 9600", UVM_LOW)
        baud_rate = 9600;
        baud_half_period = (1s / baud_rate) / 2;
    end else begin//already setup
        baud_half_period = (1s / baud_rate) / 2;
    end
endfunction:build_phase

function void uart_monitor::report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(
        get_full_name(),
        $sformatf("Basic functional coverage = %0.2f%%", uart_basic_cg.get_inst_coverage()),
        UVM_LOW
    )
endfunction:report_phase

task uart_monitor::reset_phase(uvm_phase phase);
    super.reset_phase(phase);
    phase.raise_objection(this);
    @(posedge v_intrf.rst_p);//assert the reset phase
    internal_clk_gen <= 0;
    @(negedge v_intrf.rst_p);//deassert the reset phase
    phase.drop_objection(this);
endtask:reset_phase

task uart_monitor::run_phase(uvm_phase phase);
    fork
        data_sample(1'b1);//tx
        data_sample(1'b0);//rx
        generate_internal_clk_signal();
    join_none
endtask:run_phase

task uart_monitor::generate_internal_clk_signal();
    forever begin
        if (v_intrf.rst_p === 1'b1) begin
            internal_clk_gen = 1'b0;
            @(negedge v_intrf.rst_p);
        end

        #baud_half_period;
        if (v_intrf.rst_p === 1'b1) begin
            internal_clk_gen = 1'b0;
            continue;
        end
        internal_clk_gen = ~internal_clk_gen;
    end
endtask:generate_internal_clk_signal

task uart_monitor::data_sample(bit tx_or_rx);
    bit [7:0] sampled_data;
    @(posedge internal_clk_gen);

    forever begin
        sampled_data = '0;

        if(tx_or_rx) @(negedge v_intrf.tx);
        else         @(negedge v_intrf.rx);

        #(baud_half_period/2);
        @(posedge internal_clk_gen);
        @(posedge internal_clk_gen);

        for(int i = 0; i < 8; i++)begin
            if(tx_or_rx) sampled_data[i] = v_intrf.tx;
            else         sampled_data[i] = v_intrf.rx;
            @(posedge internal_clk_gen);
        end

        if(tx_or_rx) begin
            data_tx = sampled_data;
            transaction = uart_transfer::type_id::create("tx_transaction");
            transaction.data = sampled_data;
            transaction.width = 8;
            transaction.direction = 0;
            uart_basic_cg.sample(sampled_data, transaction.width, transaction.direction, baud_rate);
            tx_ap.write(transaction);
            `uvm_info(get_full_name(), $sformatf("Data sampled on tx = %0h", data_tx), UVM_LOW)
        end else begin
            data_rx = sampled_data;
            transaction = uart_transfer::type_id::create("rx_transaction");
            transaction.data = sampled_data;
            transaction.width = 8;
            transaction.direction = 1;
            uart_basic_cg.sample(sampled_data, transaction.width, transaction.direction, baud_rate);
            rx_ap.write(transaction);
            `uvm_info(get_full_name(), $sformatf("Data sampled on rx = %0h", data_rx), UVM_LOW)
        end
    end
endtask:data_sample

`endif
