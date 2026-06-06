//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : uart_scoreboard.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 06.12.2025
//------------------------------------------------------------------------------
// Description     : Uart scoreboard for checking transactions
//------------------------------------------------------------------------------
// Changes         :
// 06.12.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __UART_SCOREBOARD_SV
`define __UART_SCOREBOARD_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class uart_scoreboard extends uvm_component;
    `uvm_component_utils(uart_scoreboard)

    uvm_tlm_analysis_fifo #(uart_transfer) tx_agent_0_fifo;
    uvm_tlm_analysis_fifo #(uart_transfer) rx_agent_0_fifo;
    uvm_tlm_analysis_fifo #(uart_transfer) tx_agent_1_fifo;
    uvm_tlm_analysis_fifo #(uart_transfer) rx_agent_1_fifo;

    int unsigned agent_0_to_1_matches;
    int unsigned agent_1_to_0_matches;
    int unsigned agent_0_to_1_pending;
    int unsigned agent_1_to_0_pending;

    extern function new(string name = "uart_scoreboard", uvm_component parent = null);
    extern function void build_phase(uvm_phase phase);
    extern task run_phase(uvm_phase phase);
    extern task compare_link(
        uvm_tlm_analysis_fifo #(uart_transfer) expected_fifo,
        uvm_tlm_analysis_fifo #(uart_transfer) actual_fifo,
        string link_name,
        ref int unsigned match_count,
        ref int unsigned pending_count
    );
    extern function void check_phase(uvm_phase phase);
    extern function void report_phase(uvm_phase phase);
endclass:uart_scoreboard

function uart_scoreboard::new(string name = "uart_scoreboard", uvm_component parent = null);
    super.new(name, parent);
endfunction:new

function void uart_scoreboard::build_phase(uvm_phase phase);
    super.build_phase(phase);
    tx_agent_0_fifo = new("tx_agent_0_fifo", this);
    rx_agent_0_fifo = new("rx_agent_0_fifo", this);
    tx_agent_1_fifo = new("tx_agent_1_fifo", this);
    rx_agent_1_fifo = new("rx_agent_1_fifo", this);
endfunction:build_phase

task uart_scoreboard::run_phase(uvm_phase phase);
    super.run_phase(phase);
    fork
        compare_link(tx_agent_0_fifo, rx_agent_1_fifo, "agent_0_to_agent_1", agent_0_to_1_matches, agent_0_to_1_pending);
        compare_link(tx_agent_1_fifo, rx_agent_0_fifo, "agent_1_to_agent_0", agent_1_to_0_matches, agent_1_to_0_pending);
    join
endtask:run_phase

task uart_scoreboard::compare_link(
    uvm_tlm_analysis_fifo #(uart_transfer) expected_fifo,
    uvm_tlm_analysis_fifo #(uart_transfer) actual_fifo,
    string link_name,
    ref int unsigned match_count,
    ref int unsigned pending_count
);
    uart_transfer expected_item;
    uart_transfer actual_item;

    forever begin
        expected_fifo.get(expected_item);
        pending_count++;
        actual_fifo.get(actual_item);

        if ((expected_item.data[7:0] !== actual_item.data[7:0]) || (expected_item.width !== actual_item.width)) begin
            `uvm_error(get_full_name(),
                $sformatf("Scoreboard mismatch on %0s. Expected %0s, received %0s",
                    link_name, expected_item.convert2string(), actual_item.convert2string()))
        end else begin
            match_count++;
            `uvm_info(get_full_name(),
                $sformatf("Scoreboard match on %0s for %0s", link_name, actual_item.convert2string()),
                UVM_LOW)
        end

        pending_count--;
    end
endtask:compare_link

function void uart_scoreboard::check_phase(uvm_phase phase);
    super.check_phase(phase);

    if (agent_0_to_1_pending != 0) begin
        `uvm_error(get_full_name(), $sformatf("Pending compare on agent_0_to_agent_1: %0d", agent_0_to_1_pending))
    end

    if (agent_1_to_0_pending != 0) begin
        `uvm_error(get_full_name(), $sformatf("Pending compare on agent_1_to_agent_0: %0d", agent_1_to_0_pending))
    end

    if (!tx_agent_0_fifo.is_empty() || !rx_agent_1_fifo.is_empty()) begin
        `uvm_error(get_full_name(), "Unconsumed transactions remain on the agent_0_to_agent_1 link")
    end

    if (!tx_agent_1_fifo.is_empty() || !rx_agent_0_fifo.is_empty()) begin
        `uvm_error(get_full_name(), "Unconsumed transactions remain on the agent_1_to_agent_0 link")
    end
endfunction:check_phase

function void uart_scoreboard::report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_full_name(),
        $sformatf("Scoreboard summary: agent_0_to_agent_1 matches=%0d, agent_1_to_agent_0 matches=%0d",
            agent_0_to_1_matches, agent_1_to_0_matches),
        UVM_LOW)
endfunction:report_phase

`endif
