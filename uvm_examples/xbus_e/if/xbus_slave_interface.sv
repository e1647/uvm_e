/*------------------------------------------------------------------------- 
File name   : xbus_slave_interface.sv
Title       : Slave BFM
Project     : XBus UVC
Created     : 2015
Description : The Slave Interface to the DUT - getting Response structs, and 
            : based on them - respond to DUT transfers
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 

`ifndef XBUS_SLAVE_BFM_INTERFACE__SV
`define XBUS_SLAVE_BFM_INTERFACE__SV

interface xbus_slave_bfm_interface (interface dut_if);

   // Range of memory addresses, handled by this slave
   parameter int min_addr = 0;
   parameter int max_addr = 0;
   

   import xbus_defines_pkg::*;

   reg [7:0] sig_data_reg;
   reg rw; 
   assign    dut_if.sig_data = ((rw == 1) ? sig_data_reg : 8'bz);

   // respond_to_transfer()
   //
   // When getting a Response item, waiting for the next transfer to start, 
   // and then - repsond to it, as instructed
   // by the The Response item - how many cycles to wait, and whether to
   //  respond with an error.  (driving Error - still not implemented)
   task automatic drive_response (input xbus_simple_resp resp);
      
      $display("Slave BFM: respond_to_transfer of size %4d ", resp.size);
      
      case (resp.read_write)
     	1:
	     do_slave_read(resp);
     	2 : 
	     begin
	     do_slave_write(resp);
	     end
     	default :
	     $display("Slave BFM: Got from the monitor unknown transfer kind");
	
      endcase // case(resp.read_write)

   endtask: drive_response



   // do_slave_write()
   // Respond to WRITE transfer
   task do_slave_write(inout xbus_simple_resp resp);
      byte data;
      
      rw = 0;
      dut_if.sig_error <= 0;   

      fork
	 for(int i=0; i < resp.size; i++)
     	   begin	   
	      if (resp.wait_states[i] > 0 )
		begin		
             	   dut_if.sig_wait <= 1;
             	   #((resp.wait_states[i]) * 10);
		end
	      dut_if.sig_wait <= 0;
	      data = dut_if.sig_data_out;
	      #10;
	      
	      slave_ram.write(resp.address + i, data);
              
     	   end 
	 @bus_monitor.reset_started;
      join_any
      
      dut_if.sig_error <= 1'bz;
      dut_if.sig_wait <= 1'bz;
      
   endtask: do_slave_write
   

   // do_slave_read()
   //
   // Respond to READ transfer
   task do_slave_read(inout xbus_simple_resp resp);
      byte data;
      
      rw = 1;
      dut_if.sig_error <= 0;

      fork
	 for(int i=0; i <resp.size; i++)
     	   begin	   
              if (resp.wait_states[i] > 0) 
       		begin
             	   dut_if.sig_wait <= 1;
             	   dut_if.sig_data_out <= 32'bz;
             	   #((resp.wait_states[i]) * 10);
 		end           
	      
              dut_if.sig_wait <= 0;
              
              slave_ram.read(resp.address + i, data);
	      
              resp.data[i] = data;
	      
              dut_if.sig_data_out <= data;
              #10;
	      
     	   end // for (int i=0; i <resp.size; i++)
	 @bus_monitor.reset_started;
      join_any
      
      dut_if.sig_wait <= 1'bz;
      dut_if.sig_error <= 1'bz;
      sig_data_reg  <= 32'bz;
      
   endtask: do_slave_read
   
endinterface : xbus_slave_bfm_interface


   

`endif // XBUS_SLAVE_BFM_INTERFACE__SV