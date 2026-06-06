//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : uart_driver.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 02.12.2025
//------------------------------------------------------------------------------
// Description     : Uart driver for sending transactions through uart
//------------------------------------------------------------------------------
// Changes         :
// 02.12.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __UART_DRIVER_SV
`define __UART_DRIVER_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class uart_driver extends uvm_driver;

    virtual interface uart_intrf v_intrf;
    protected uart_transfer transaction;
    int baud_rate;
    int setup_count;
    bit internal_clk_gen;
    bit setup_done;
    time baud_half_period;
    bit force_cts_busy;

    uvm_active_passive_enum active;

    `uvm_component_utils(uart_driver)

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction:new

    extern function void build_phase(uvm_phase phase);
    extern task          reset_phase(uvm_phase phase);
    extern task          main_phase(uvm_phase phase);

endclass:uart_driver

function void uart_driver::build_phase(uvm_phase phase);
    super.build_phase(phase);
        if(!uvm_config_db#(virtual uart_intrf)::get(this, "", "v_intrf", v_intrf))begin
           `uvm_fatal(get_type_name(), {"Virtual interface must be set for:", get_full_name(), ".v_intrf"})
        end
        if(!uvm_config_db#(int)::get(this, "", "baud_rate", baud_rate))begin
           `uvm_info(get_full_name(), "Setting the default Baud Rate value of 9600", UVM_LOW)
            baud_rate = 9600;
            baud_half_period = (1s / baud_rate) / 2;
        end else begin
            baud_half_period = (1s / baud_rate) / 2;
        end
endfunction:build_phase

task uart_driver::reset_phase(uvm_phase phase);
    super.reset_phase(phase);
    phase.raise_objection(this);

    @(posedge v_intrf.rst_p);//assert the reset phase
    v_intrf.tx  <= 'b1;//setting the line at high after reset
    v_intrf.cts <= 'b0;
    internal_clk_gen <= 'b0;//reseting the clock signal
    v_intrf.uart_clk <= internal_clk_gen;
    setup_done <= 'b0;
    setup_count <= 0;
    force_cts_busy <= 'b0;
    @(negedge v_intrf.rst_p);

    phase.drop_objection(this);
endtask:reset_phase

task uart_driver::main_phase(uvm_phase phase);
    super.main_phase(phase);
    `uvm_info(get_full_name(), "Entering main phase", UVM_LOW)
    fork
        begin
            bit abort_transaction;
            if (active == UVM_ACTIVE) begin
                forever begin
                    seq_item_port.get_next_item(req);
                    transaction = uart_transfer'(req);//casting to the uart_transfer
                    abort_transaction = 1'b0;

                    while ((setup_done === 0) || (v_intrf.rst_p === 1'b1)) begin
                        @(posedge v_intrf.clk or negedge v_intrf.rst_p);
                    end
                    a_trans_setup: assert (setup_done === 1'b1)//a_trans_setup assertion from the v_plan
                    else `uvm_error("a_trans_setup", "attempted to start a UART transaction before setup completed")
                    `uvm_info(get_full_name(), $sformatf("Start sending a new transaction %0s at the time: %0t", transaction.convert2string(), $time), UVM_LOW)

                    // Wait until the peer advertises that it can receive.
                    if (v_intrf.rts != 0) begin
                        @(negedge v_intrf.rts or posedge v_intrf.rst_p);
                        if (v_intrf.rst_p === 1'b1) abort_transaction = 1'b1;
                    end

                    if (!abort_transaction) begin
                        @(posedge internal_clk_gen or posedge v_intrf.rst_p);
                        if (v_intrf.rst_p === 1'b1) abort_transaction = 1'b1;
                    end

                    if (abort_transaction) begin
                        v_intrf.tx <= 1'b1;
                        seq_item_port.item_done();
                        continue;
                    end

                    v_intrf.tx <= 1'b0;
                    @(posedge internal_clk_gen or posedge v_intrf.rst_p);//waiting 1 clock pulse
                    if (v_intrf.rst_p === 1'b1) abort_transaction = 1'b1;

                    for(int i = 0; (i < 8) && !abort_transaction; i++)begin
                        v_intrf.tx <= transaction.data[i];
                        @(posedge internal_clk_gen or posedge v_intrf.rst_p);
                        if (v_intrf.rst_p === 1'b1) abort_transaction = 1'b1;
                    end

                    if (abort_transaction) begin
                        v_intrf.tx <= 1'b1;
                        seq_item_port.item_done();
                        continue;
                    end

                    // Drive the stop bit and return the line to idle.
                    v_intrf.tx <= 1'b1;
                    @(posedge internal_clk_gen or posedge v_intrf.rst_p);

                    if (v_intrf.rst_p === 1'b1) begin
                        v_intrf.tx <= 1'b1;
                        seq_item_port.item_done();
                        continue;
                    end

                    `uvm_info(get_full_name(), $sformatf("Finished sending the transaction %0s at the time: %0t", transaction.convert2string(), $time), UVM_LOW)
                    seq_item_port.item_done();//releasing the packet
                end
            end
        end
        forever begin//clock generator
            if (v_intrf.rst_p === 1'b1) begin
                internal_clk_gen <= 1'b0;
                v_intrf.uart_clk <= 1'b0;
                setup_done <= 1'b0;
                setup_count <= 0;
                @(negedge v_intrf.rst_p);
            end

            #baud_half_period;
            if (v_intrf.rst_p === 1'b1) begin
                continue;
            end

            if(setup_count == 18) setup_done = 1;//added with 3 more to be sure that the DUT is configured, 16 is defined in the datasheet
            else setup_count = setup_count + 1;
            internal_clk_gen = ~internal_clk_gen;
            v_intrf.uart_clk <= internal_clk_gen;
        end
        forever begin
            while ((setup_done === 0) || (v_intrf.rst_p === 1'b1)) begin
                v_intrf.cts <= force_cts_busy ? 1'b1 : 1'b0;
                @(posedge v_intrf.clk or negedge v_intrf.rst_p);
            end

            if (force_cts_busy) begin
                v_intrf.cts <= 1'b1;
                @(posedge v_intrf.clk);
                continue;
            end

            // Local CTS is active low when this endpoint can receive. Raise it
            // for the duration of a receive frame to apply backpressure to the
            // peer transmitter through the testbench cross-connect.
            v_intrf.cts <= 1'b0;
            while ((v_intrf.rx !== 1'b0) && !force_cts_busy && (v_intrf.rst_p !== 1'b1)) begin
                @(posedge v_intrf.clk or posedge v_intrf.rst_p);
            end
            if (v_intrf.rst_p === 1'b1) begin
                v_intrf.cts <= force_cts_busy ? 1'b1 : 1'b0;
                continue;
            end
            if (force_cts_busy) begin
                v_intrf.cts <= 1'b1;
                @(posedge v_intrf.clk);
                continue;
            end
            v_intrf.cts <= 1'b1;
            for (int i = 0; i < 9; i++) begin
                @(posedge internal_clk_gen or posedge v_intrf.rst_p);
                if (v_intrf.rst_p === 1'b1) begin
                    break;
                end
            end
            v_intrf.cts <= force_cts_busy ? 1'b1 : 1'b0;
            @(posedge internal_clk_gen or posedge v_intrf.rst_p);
        end
        forever begin
            @(posedge v_intrf.rst_p);
            v_intrf.tx <= 1'b1;
            v_intrf.cts <= force_cts_busy ? 1'b1 : 1'b0;
            internal_clk_gen <= 1'b0;
            v_intrf.uart_clk <= 1'b0;
            setup_done <= 1'b0;
            setup_count <= 0;
        end
    join

endtask:main_phase

`endif
