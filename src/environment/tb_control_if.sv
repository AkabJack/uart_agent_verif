//------------------------------------------------------------------------------
// Project         : wbuart_uvm_verification
// Module          : tb_control_if.sv
// Autor           : Nistor Ciprian Alexandru
// Data            : 31.05.2026
//------------------------------------------------------------------------------
// Description     : Testbench control interface for reset injection
//------------------------------------------------------------------------------

`ifndef __TB_CONTROL_IF_SV
`define __TB_CONTROL_IF_SV

interface tb_control_if;
    logic reset_req;

    task automatic pulse_reset(time high_time = 300ns);
        reset_req <= 1'b1;
        #high_time;
        reset_req <= 1'b0;
    endtask:pulse_reset

    initial begin
        reset_req = 1'b0;
    end
endinterface:tb_control_if

`endif
