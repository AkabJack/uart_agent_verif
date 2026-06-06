//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : wb_uart_environment.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 24.11.2025
//------------------------------------------------------------------------------
// Description     : Verification environment for instantiating the agents
//------------------------------------------------------------------------------
// Changes         :
// 24.11.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __WB_UART_ENVIRONMENT_SV
`define __WB_UART_ENVIRONMENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class uart_traffic_environment extends uvm_env;
    `uvm_component_utils(uart_traffic_environment);

    uart_agent      uart_ag_0;
    uart_agent      uart_ag_1;
    uart_scoreboard uart_sb;

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        uart_ag_0 = uart_agent::type_id::create("uart_agent_0", this);
        uart_ag_1 = uart_agent::type_id::create("uart_agent_1", this);
        uart_sb   = uart_scoreboard::type_id::create("uart_scoreboard", this);
    endfunction:build_phase

    virtual function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        uart_ag_0.u_monitor.tx_ap.connect(uart_sb.tx_agent_0_fifo.analysis_export);
        uart_ag_0.u_monitor.rx_ap.connect(uart_sb.rx_agent_0_fifo.analysis_export);
        uart_ag_1.u_monitor.tx_ap.connect(uart_sb.tx_agent_1_fifo.analysis_export);
        uart_ag_1.u_monitor.rx_ap.connect(uart_sb.rx_agent_1_fifo.analysis_export);
    endfunction:connect_phase

    //  Constructor: new
    function new(string name = "uart_traffic_environment", uvm_component parent = null);
        super.new(name, parent);
    endfunction:new

endclass:uart_traffic_environment

`endif
