//--------------------------------------------------------------------------- 
//File name   : tb_xcore.v
//Title       : Verilog testbench for XCore demo
//Project     : XCore eVC
//Developers  : Richard Vialls, Black Cat Electronics Ltd
//Created     : 22-May-2002
//Description : 
//Notes       : Modified by e1647: uses xbus_clkgen.sv instead of clkgen.v.
//--------------------------------------------------------------------------- 
//Copyright (c) 2015 Cadence Design Systems,Inc.All rights reserved worldwide
//(Acquired from Verisity Design,Inc.,2005).
//Please refer to the terms and conditions in $IPCM_HOME

//---------------------------------------------------------------------------
`timescale 1ns/1ns

`ifndef TB_XCORE__SV
`define TB_XCORE__SV



`include "xbus_if.sv"
`include "xbus_clkgen.sv"
`include "clock_and_reset_interface.sv"
`include "xbus_defines.sv"
`include "simple_ram.sv"
`include "xbus_monitor_interface.sv"
`include "xbus_master_interface.sv"
//`include "xbus_slave_interface.sv"
`include "xbus_arbiter_interface.sv"

 `include "xserial_if.sv"
 `include "xserial_defines.sv"
 `include "xserial_agent_interface.sv"
 `include "xserial_monitor_interface.sv"
 `include "xserial_bfm_interface.sv"
 	
`include "xcore_if.sv"
`include "xcore_monitor_interface.sv"

module xcore_tb;

     import xserial_defines_pkg::*;
     import xbus_defines_pkg::*;

   logic clk;
   logic rst;

   // XBus signals
   reg xbus_clock;
   reg xbus_reset;
   reg xbus_start;
   reg [15:0] xbus_addr;
   reg [1:0] xbus_size;
   reg xbus_read;
   reg xbus_write;
   reg xbus_bip;
   wire [7:0] xbus_data;
   wire xbus_wait;
   wire xbus_error;
   reg xbus_grant;
   reg xbus_request; 


//assign xbus_request=|xbus_if.sig_request ;
assign xbus_request=xbus_if.sig_request[0] ;
assign xbus_grant=|xbus_if.sig_grant;
   
   // XCore signals
   reg [15:8] base_addr;
   
   
  
   // Clock
   xbus_clkgen clkgen(clk);

   // Clocks and reset control
   clock_and_reset_interface   clock_and_reset (
						.clk(clk),
						.rst(rst)
                                                );

   assign  xserial_tx_if.sig_clock = clk;
   assign  xserial_rx_if.sig_clock = clk;
   assign  xserial_tx_if.sig_reset = rst;
   assign  xserial_rx_if.sig_reset = rst;
   assign  xbus_if.sig_clock = clk;
   assign  xbus_if.sig_reset = rst;
   
   initial
      begin
         xcore_if.sig_base_addr[15:8] = 8'b00000000;
      end
   
   
   always @(xserial_tx_monitor_if.frame_start)
   begin
      ->xcore_monitor_if.rx_frame_start;
   end

   xcore xcore(.base_addr(xcore_if.sig_base_addr),
               .xbus_clock(xbus_if.sig_clock),
               .xbus_reset(xbus_if.sig_reset),
               .xbus_start(xbus_if.sig_start),
               .xbus_request(xbus_request),
               .xbus_grant(xbus_grant),
               .xbus_addr(xbus_if.sig_addr),
               .xbus_size(xbus_if.sig_size),
               .xbus_read(xbus_if.sig_read),
               .xbus_write(xbus_if.sig_write),
               .xbus_bip(xbus_if.sig_bip),
               .xbus_data(xbus_if.sig_data),
               .xbus_wait(xbus_if.sig_wait),
               .xbus_error(xbus_if.sig_error),
               .xserial_rx_clock(xserial_rx_if.sig_clock),
               .xserial_rx_data(xserial_rx_if.sig_data),
               .xserial_tx_clock(xserial_tx_if.sig_clock),
               .xserial_tx_data(xserial_tx_if.sig_data));

xcore_if xcore_if();

xcore_monitor_interface xcore_monitor_if (xcore_if);
	
	
xserial_if xserial_tx_if();
xserial_if xserial_rx_if();


assign xcore_if.sig_reset = xbus_if.sig_reset;
assign xcore_if.sig_flow = xcore.flow;
assign xcore_if.sig_halt_int = xcore.in_chan_inst.flow_halt_int;
assign xcore_if.sig_item_count =xcore.in_chan_inst.item_count;

xserial_agent_interface xserial_agent_if(xserial_rx_if);

xserial_monitor_interface xserial_tx_monitor_if (xserial_rx_if);
xserial_monitor_interface xserial_rx_monitor_if (xserial_tx_if);	

xserial_bfm_interface xserial_bfm_if (xserial_rx_if);
		   
	   
   // XBus Interface
   xbus_if  #(.num_of_masters(2)) xbus_if();

  
	   
   // BUS MONITOR
   xbus_monitor_interface bus_monitor (xbus_if);
   // BUS ARBITER
   xbus_arbiter_interface bus_arbiter (xbus_if);

   // MASTER BFM
   xbus_master_bfm_interface #(.master_id(0)) master_bfm0 (xbus_if); 
   xbus_master_bfm_interface #(.master_id(1)) master_bfm1 (xbus_if);
   // Memory
   simple_ram slave_ram();   
   	   
endmodule // xcore_tb

 `endif // TB_XCORE__SV