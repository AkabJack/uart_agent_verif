//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : base_test.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 21.12.2025
//------------------------------------------------------------------------------
// Description     : Base test for running a test
//------------------------------------------------------------------------------
// Changes         :
// 21.12.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __BASE_TEST_SV
`define __BASE_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

typedef class virtual_sequencer;
//add typedef class for wishbone_b4

class base_test extends uvm_test;
    uart_traffic_environment environment;
    virtual_sequencer   v_sequencer;
    virtual tb_control_if tb_ctrl_vif;

    `uvm_component_utils(base_test)

    function new(string name = "base_test", uvm_component parent);
        super.new(name, parent);
    endfunction:new

    extern virtual function void build_phase(uvm_phase phase);
    extern virtual function void connect_phase(uvm_phase phase);
    extern virtual function void end_of_elaboration_phase(uvm_phase phase);
    extern virtual task          main_phase(uvm_phase phase);
    extern virtual task          run_burst(
                                    int unsigned agent_id,
                                    int unsigned num_transactions,
                                    time initial_delay = 0ns,
                                    bit [31:0] start_data = 'h55,
                                    bit [31:0] data_stride = 1,
                                    int unsigned transfer_width = 8
                                  );
    extern virtual task          run_dual_burst(
                                    int unsigned agent_0_count,
                                    int unsigned agent_1_count,
                                    time agent_0_delay = 0ns,
                                    time agent_1_delay = 0ns,
                                    bit [31:0] agent_0_start_data = 'h10,
                                    bit [31:0] agent_1_start_data = 'h80
                                  );
    extern virtual task          set_baud_agent(int unsigned agent_id, int baud_rate);
    extern virtual task          set_baud_all(int baud_rate);
    extern virtual task          wait_for_baud_settle(int unsigned settle_cycles = 6);
    extern virtual task          set_receiver_busy(int unsigned agent_id, bit busy);
    extern virtual task          pulse_reset(time high_time = 300ns);
endclass:base_test

function void base_test::build_phase(uvm_phase phase);
    super.build_phase(phase);
    environment = uart_traffic_environment::type_id::create("uart_traffic_env", this);
    v_sequencer = virtual_sequencer::type_id::create("env_v_seq", this);
    // Set the UART agent active and register the default sequence on its sequencer
    uvm_config_db #(uvm_active_passive_enum)::set(this, "uart_traffic_env.uart_agent_0", "is_active", UVM_ACTIVE);
    uvm_config_db #(uvm_active_passive_enum)::set(this, "uart_traffic_env.uart_agent_1", "is_active", UVM_ACTIVE);

    if (!uvm_config_db#(virtual tb_control_if)::get(this, "", "tb_ctrl_vif", tb_ctrl_vif)) begin
        `uvm_warning(get_full_name(), "tb_ctrl_vif was not set; reset-on-the-fly tests will not be available")
    end
endfunction:build_phase

function void base_test::connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    v_sequencer.u_seq_0 = environment.uart_ag_0.u_sequencer;
    v_sequencer.u_seq_1 = environment.uart_ag_1.u_sequencer;
endfunction:connect_phase

task base_test::main_phase(uvm_phase phase);
    phase.raise_objection(this);
        fork
            begin
                run_burst(0, 1, 20ns, 'h55, 1, 8);
                run_burst(1, 1, 20ns, 'haa, 1, 8);
                #2ms;
            end
            begin
                #50ms;
                `uvm_fatal(get_full_name(), "Test wasn't finished after 50ms")
            end
        join_any
        disable fork;//disable the timeout
    phase.drop_objection(this);
endtask:main_phase

task base_test::run_burst(
    int unsigned agent_id,
    int unsigned num_transactions,
    time initial_delay = 0ns,
    bit [31:0] start_data = 'h55,
    bit [31:0] data_stride = 1,
    int unsigned transfer_width = 8
);
    seq_send_burst burst_seq;

    if (num_transactions == 0) begin
        return;
    end

    if (initial_delay > 0) begin
        #initial_delay;
    end

    burst_seq = seq_send_burst::type_id::create($sformatf("burst_seq_agent_%0d_%0t", agent_id, $time));
    burst_seq.num_transactions = num_transactions;
    burst_seq.start_data       = start_data;
    burst_seq.data_stride      = data_stride;
    burst_seq.transfer_width   = transfer_width;

    if (agent_id == 0) begin
        burst_seq.start(v_sequencer.u_seq_0);
    end else begin
        burst_seq.start(v_sequencer.u_seq_1);
    end
endtask:run_burst

task base_test::run_dual_burst(
    int unsigned agent_0_count,
    int unsigned agent_1_count,
    time agent_0_delay = 0ns,
    time agent_1_delay = 0ns,
    bit [31:0] agent_0_start_data = 'h10,
    bit [31:0] agent_1_start_data = 'h80
);
    fork
        run_burst(0, agent_0_count, agent_0_delay, agent_0_start_data, 1, 8);
        run_burst(1, agent_1_count, agent_1_delay, agent_1_start_data, 1, 8);
    join
endtask:run_dual_burst

task base_test::set_baud_agent(int unsigned agent_id, int baud_rate);
    time baud_half_period;

    baud_half_period = (1s / baud_rate) / 2;

    if (agent_id == 0) begin
        environment.uart_ag_0.u_driver.baud_rate        = baud_rate;
        environment.uart_ag_0.u_driver.baud_half_period = baud_half_period;
        environment.uart_ag_0.u_monitor.baud_rate       = baud_rate;
        environment.uart_ag_0.u_monitor.baud_half_period = baud_half_period;
    end else begin
        environment.uart_ag_1.u_driver.baud_rate        = baud_rate;
        environment.uart_ag_1.u_driver.baud_half_period = baud_half_period;
        environment.uart_ag_1.u_monitor.baud_rate       = baud_rate;
        environment.uart_ag_1.u_monitor.baud_half_period = baud_half_period;
    end
endtask:set_baud_agent

task base_test::set_baud_all(int baud_rate);
    set_baud_agent(0, baud_rate);
    set_baud_agent(1, baud_rate);
    wait_for_baud_settle();
    `uvm_info(get_full_name(),
        $sformatf("Updated both UART agents to %0d baud and waited for the new baud clocks to settle", baud_rate),
        UVM_LOW)
endtask:set_baud_all

task base_test::wait_for_baud_settle(int unsigned settle_cycles = 6);
    if (settle_cycles == 0) begin
        return;
    end

    fork
        begin
            repeat (settle_cycles) @(posedge environment.uart_ag_0.u_driver.v_intrf.uart_clk);
        end
        begin
            repeat (settle_cycles) @(posedge environment.uart_ag_1.u_driver.v_intrf.uart_clk);
        end
    join

    #1ps;
endtask:wait_for_baud_settle

task base_test::set_receiver_busy(int unsigned agent_id, bit busy);
    if (agent_id == 0) begin
        environment.uart_ag_0.u_driver.force_cts_busy = busy;
        while (environment.uart_ag_0.u_driver.v_intrf.cts !== busy) begin
            @(posedge environment.uart_ag_0.u_driver.v_intrf.clk);
        end
        while (environment.uart_ag_1.u_driver.v_intrf.rts !== busy) begin
            @(posedge environment.uart_ag_1.u_driver.v_intrf.clk);
        end
    end else begin
        environment.uart_ag_1.u_driver.force_cts_busy = busy;
        while (environment.uart_ag_1.u_driver.v_intrf.cts !== busy) begin
            @(posedge environment.uart_ag_1.u_driver.v_intrf.clk);
        end
        while (environment.uart_ag_0.u_driver.v_intrf.rts !== busy) begin
            @(posedge environment.uart_ag_0.u_driver.v_intrf.clk);
        end
    end

    `uvm_info(get_full_name(),
        $sformatf("Receiver busy override for agent %0d set to %0b", agent_id, busy),
        UVM_LOW)
endtask:set_receiver_busy

task base_test::pulse_reset(time high_time = 300ns);
    if (tb_ctrl_vif == null) begin
        `uvm_fatal(get_full_name(), "tb_ctrl_vif is null; cannot inject reset")
    end

    `uvm_info(get_full_name(), $sformatf("Pulsing reset for %0t", high_time), UVM_LOW)
    tb_ctrl_vif.pulse_reset(high_time);
endtask:pulse_reset

function void base_test::end_of_elaboration_phase(uvm_phase phase);
    uvm_top.print_topology();
endfunction:end_of_elaboration_phase

`endif
