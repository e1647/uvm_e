//--------------------------------------------------------------------------- 
//File name   : tb_xserial.v
//Title       : Verilog testbench for XSerial eVC demo
//Project     : XSerial eVC
//Developers  : Richard Vialls
//Created     : 09-May-2002
//Description : 
//Notes       : 
//--------------------------------------------------------------------------- 
//Copyright (c) 2005-20010 Cadence Design Systems, Inc. All rights reserved worldwide.
//Please refer to the terms and conditions in $IPCM_HOME.
//--------------------------------------------------------------------------- 
 `include "dut.v"
 `include "in_chan.v"
 `include "out_chan.v"
 `include "xserial_if.sv"
 `include "xserial_defines.sv"
 `include "xserial_agent_interface.sv"
 `include "xserial_monitor_interface.sv"
 `include "xserial_bfm_interface.sv"

  	
module xserial_evc_demo;
   
import xserial_defines_pkg::*;
  
  

   
   reg reset;
   reg clock;
   reg port_a_in_data;
   wire port_a_err;
   wire port_a_out_data;
   reg port_b_in_data;
   wire port_b_err;
   wire port_b_out_data;
   reg port_c_in_data;
   wire port_c_err;
   wire port_c_out_data;
 
   
   xserial_if dut_tx_if0();
   xserial_if dut_rx_if0();
  
   xserial_if dut_tx_if1();
   xserial_if dut_rx_if1();
   
   xserial_if dut_tx_if2();
   xserial_if dut_rx_if2();

   router  router(.reset(reset),
                  .clock(clock),
                  .port_a_in_data(dut_tx_if0.sig_data),
                  .port_a_err(port_a_err),
                  .port_a_out_data(dut_rx_if0.sig_data),
                  .port_b_in_data(dut_tx_if1.sig_data),
                  .port_b_err(port_b_err),
                  .port_b_out_data(dut_rx_if1.sig_data),
                  .port_c_in_data(dut_tx_if2.sig_data),
                  .port_c_err(port_c_err),
                  .port_c_out_data(dut_rx_if2.sig_data));
 
 
 assign dut_tx_if0.sig_clock = clock;
 assign dut_tx_if0.sig_reset = reset;
            
 assign dut_tx_if1.sig_clock = clock;
 assign dut_tx_if1.sig_reset = reset;
            
 assign dut_tx_if2.sig_clock = clock;
 assign dut_tx_if2.sig_reset = reset;
 
 

 assign dut_rx_if0.sig_clock = clock;
 assign dut_rx_if0.sig_reset = reset;
            
 assign dut_rx_if1.sig_clock = clock;
 assign dut_rx_if1.sig_reset = reset;
            
 assign dut_rx_if2.sig_clock = clock;
 assign dut_rx_if2.sig_reset = reset;
 
  xserial_agent_interface xserial_agent_if(dut_tx_if0);
  
  xserial_monitor_interface xserial_tx_monitor_if0 (dut_tx_if0);
  xserial_monitor_interface xserial_rx_monitor_if0 (dut_rx_if0);
  xserial_bfm_interface xserial_bfm_if0 (dut_tx_if0);

  xserial_monitor_interface xserial_tx_monitor_if1 (dut_tx_if1);
  xserial_monitor_interface xserial_rx_monitor_if1 (dut_rx_if1);
  xserial_bfm_interface xserial_bfm_if1(dut_tx_if1);
	
 
  xserial_monitor_interface xserial_tx_monitor_if2 (dut_tx_if2);
  xserial_monitor_interface xserial_rx_monitor_if2 (dut_rx_if2);
  xserial_bfm_interface xserial_bfm_if2 (dut_tx_if2);
		
			
   always
      #100 clock = ~clock;


   initial
      begin
         reset = 1'b1;
         clock = 1'b1;
         #500 reset = 1'b0;
      end // initial begin
   
endmodule // xserial_evc_demo
