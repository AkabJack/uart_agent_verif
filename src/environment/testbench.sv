//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : testbench.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 23.11.2025
//------------------------------------------------------------------------------
// Description     : Testbench for referencing the DUT and to connect to the 
// verification environment 
//------------------------------------------------------------------------------
// Changes         :
// 23.11.2025 (NCA): Initial commit
//------------------------------------------------------------------------------
`ifndef __TESTBENCH_SV
`define __TESTBENCH_SV

`include "uvm_macros.svh"
import uvm_pkg::*;

`define DEF_ADDR_SIZE 32
`define DEF_DATA_SIZE 32

module testbench;
  logic clk;
  logic rst_p;
  logic rst_base_p;

  // 200 MHz clock: 5 ns period, toggle every 2.5 ns
  initial clk = 1'b1;
  always #2.5 clk = ~clk;

  tb_control_if tb_ctrl();

  assign rst_p = rst_base_p | tb_ctrl.reset_req;

  // Active-high reset, release after a few cycles
  initial begin
    rst_base_p = 1'b0;
    #10 rst_base_p = 1'b1;
    #20 rst_base_p = 1'b0;
  end

  uart_intrf    uart_ref_intrf_0 (clk, rst_p);
  uart_intrf    uart_ref_intrf_1 (clk, rst_p);

  //---------------UART Connections between agents---------------//
  assign uart_ref_intrf_0.rx = uart_ref_intrf_1.tx;
  assign uart_ref_intrf_1.rx = uart_ref_intrf_0.tx;

  assign uart_ref_intrf_0.rts = uart_ref_intrf_1.cts;
  assign uart_ref_intrf_1.rts = uart_ref_intrf_0.cts;

  initial begin
    uvm_config_db #(virtual interface uart_intrf)::set(null, "uvm_test_top.uart_traffic_env.uart_agent_0.*", "v_intrf", uart_ref_intrf_0);
    uvm_config_db #(virtual interface uart_intrf)::set(null, "uvm_test_top.uart_traffic_env.uart_agent_1.*", "v_intrf", uart_ref_intrf_1);
    uvm_config_db #(virtual tb_control_if)::set(null, "uvm_test_top", "tb_ctrl_vif", tb_ctrl);
    run_test();//start test
  end

endmodule:testbench


`endif
