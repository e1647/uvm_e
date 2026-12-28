/*---------------------------------------------------------------------------
File name   : tb_xbus.sv
Title       : Verilog testbench for XBus eVC demo
Project     : XBus eVC
Developers  : 
Created     : 2001
Modified    : 2015
Description : 
Notes       : Modified by e1647: uses xbus_clkgen.sv instead of clkgen.v.
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 
`ifndef TB_XBUS__SV
`define TB_XBUS__SV

`include "xbus_if.sv"
`include "xbus_clkgen.sv"
`include "arbiter_dut.v"

`include "clock_and_reset_interface.sv"


`include "xbus_defines.sv"
`include "simple_ram.sv"
`include "xbus_monitor_interface.sv"
`include "xbus_master_interface.sv"
`include "xbus_slave_interface.sv"
`include "xbus_arbiter_interface.sv"

module xbus_evc_demo;
   import xbus_defines_pkg::*;
   
   logic clk;
   logic rst;

   logic [31:0] clock_period;

   wire read_dut, write_dut;

   // XBus Interface
   xbus_if  #(.num_of_masters(2)) dut_if();

   // Clock
   xbus_clkgen clkgen(clk);



   wire [1:0][15:0] master_address;
   wire [1:0] [7:0] master_data;
   wire [1:0] [1:0] master_size;
   wire [1:0] 	    master_read;
   wire [1:0] 	    master_write;
   wire [1:0] 	    master_bip;
   wire [1:0] 	    slave_ctrl;
   wire [1:0] 	    master_active;


   //@@@@ do we need these finals?
   reg [7:0] 	    final_master_data;
   reg 		    final_master_read;
   reg 		    final_master_write;
   reg 		    final_slave_ctrl;
   reg [15:0] 	    final_address;
   reg [1:0] 	    final_size;
   reg 		    final_bip;


   // Multiple Masters DUT
   always @(master_active or master_address or master_data  or master_size or master_read or master_write or master_bip or slave_ctrl)
     begin
	if(master_active[0])
	  begin
	     final_master_data = master_data[0];
	     final_address = master_address[0];
	     final_size = master_size[0];
	     final_master_read = master_read[0];
	     final_master_write = master_write[0];
	     final_bip = master_bip[0];
	     final_slave_ctrl = slave_ctrl[0];
	  end
	else if(master_active[1])
	  begin
	     final_master_data = master_data[1];
	     final_address = master_address[1];
	     final_size = master_size[1];
	     final_master_read = master_read[1];
	     final_master_write = master_write[1];
	     final_bip = master_bip[1];
	     final_slave_ctrl = slave_ctrl[1];
	  end
     end



   // Multiple Slaves DUT
   
   wire [3:0] [7:0] slave_data;
   wire [3:0] 	    slave_error;
   wire [3:0] 	    slave_wait;
   reg [3:0] 	    slave_active=0;
   reg [15:0] 	    address;
   reg 		    flag = 0;
   reg [7:0] 	    final_slave_data;
   reg 		    final_slave_wait;
   reg 		    final_slave_error;
   
   always @(posedge clk)
     if(dut_if.sig_grant[0] || dut_if.sig_grant[1])
       flag = 1'b1;
   
   always @(negedge clk)
     if(flag)
       begin
	  address = dut_if.sig_addr;
	  flag = 1'b0;
       end
   
   always @(address)
     begin
	if(address < 16'h4000) slave_active = 4'h1;
	else if(address < 16'h8000) slave_active = 4'h2;
	else if(address < 16'hC000) slave_active = 4'h4;
	else slave_active = 4'h8;
     end
   
   always @(slave_data or slave_active or slave_wait or slave_error)
     begin
	case(slave_active)
	  4'h1: begin
             final_slave_data = slave_data[0];
             final_slave_wait = slave_wait[0];
             final_slave_error = slave_error[0];
          end
	  4'h2: begin
             final_slave_data = slave_data[1];
             final_slave_wait = slave_wait[1];
             final_slave_error = slave_error[1];
          end
	  4'h4: begin
             final_slave_data = slave_data[2];
             final_slave_wait = slave_wait[2];
             final_slave_error = slave_error[2];
          end
	  default: begin
             final_slave_data = slave_data[3];
             final_slave_wait = slave_wait[3];
             final_slave_error = slave_error[3];
          end
	endcase
     end
   

   assign dut_if.sig_data = final_slave_ctrl? final_slave_data:final_master_data;   

   

   // TB Components
   //
   
    
   // Interfaces - implementing communication with the DUT
  

   // BUS MONITOR
   xbus_monitor_interface bus_monitor (dut_if);
   // BUS ARBITER
   xbus_arbiter_interface bus_arbiter (dut_if);
   // Clocks and reset control
   clock_and_reset_interface   clock_and_reset (
                                              .clk(clk),
                                              .rst(rst)
                                                );
   // MASTER BFM
   xbus_master_bfm_interface #(.master_id(0)) master_bfm0 (dut_if); 
   xbus_master_bfm_interface #(.master_id(1)) master_bfm1 (dut_if);
   // SLAVE BFM
   xbus_slave_bfm_interface #(.min_addr(0),        .max_addr(16'h7fff)) slave_bfm0 (dut_if);
   xbus_slave_bfm_interface #(.min_addr(16'h8000), .max_addr(16'hffff)) slave_bfm1 (dut_if);  
   // Memory
   simple_ram slave_ram();

   
   // DUT
   //
   arbiter_dut dut  (
		    .clk(dut_if.sig_clock),
		    .rst(dut_if.sig_reset),
		    .sig_start(dut_if.sig_start),
		    .sig_bip(dut_if.sig_bip),
		    .sig_wait(dut_if.sig_wait),
		    .sig_error(dut_if.sig_error),
		    .sig_request(dut_if.sig_request),
		    .sig_grant(dut_if.sig_grant)
		    );
   ///
   assign dut_if.sig_clock = clk;
   assign dut_if.sig_reset = rst;


endmodule // xbus_evc_demo


 `endif // TB_XBUS__SV