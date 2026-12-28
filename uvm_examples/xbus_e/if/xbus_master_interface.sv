/*------------------------------------------------------------------------- 
File name   : xbus_master_interface.sv
Title       : Master BFM
Project     : XBus UVC
Created     : 2015
Description : Interface of the XBUS Master BFM. To be used both by e and
            : sequencers.
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 

`ifndef XBUS_MASTER_BFM_INTERFACE__SV
`define XBUS_MASTER_BFM_INTERFACE__SV

interface xbus_master_bfm_interface (interface dut_if);

   parameter int master_id = 0;

   reg [7:0] sig_data_reg;
    
   assign    dut_if.sig_data = ((dut_if.rw == 2) ? dut_if.sig_data_out : 8'bz);

   import xbus_defines_pkg::*;
  
   // Tasks for driving transactions
   //
   
   initial
   begin
   	dut_if.sig_request[master_id] <= 0;
   end
   
   
   task automatic arbitrate_for_bus();
      $display("Master %4d BFM: arbitrate_for_bus", master_id);
      @(posedge dut_if.sig_start);
      dut_if.sig_request[master_id] <= 1;
      
     @(posedge dut_if.sig_grant[master_id]);
     @(posedge dut_if.sig_clock);
     
      dut_if.sig_request[master_id] <= 0;      
   endtask: arbitrate_for_bus


   
   // Drives the Address Phase of the transfer
   task drive_address_phase(inout xbus_simple_trans trans);
      $display("Master %4d BFM: drive_address_phase", master_id);

      dut_if.sig_addr <= trans.address;
      drive_size(trans.size);      
      drive_read_write(trans.read_write);
      @(posedge dut_if.sig_clock);
      dut_if.sig_addr <= 32'bz;
      dut_if.sig_size <= 2'bz;
      dut_if.sig_read <= 1'bz;
      dut_if.sig_write <= 1'bz;	
   endtask: drive_address_phase

   
   // Drives data phase of the transfer
   task drive_data_phase(inout xbus_simple_trans trans);
      fork
      	 for(int i=0;  i<=trans.size-1;  i++)          	 
      	   begin
      	      if (i == (trans.size-1))
      		begin
      		   dut_if.sig_bip <= 0;		
      		end
      	      else
      		begin
      		   dut_if.sig_bip <= 1;		
      		end
      	      case (trans.read_write)
      		1  :  read_byte(trans.data[i]);
      		2  :  write_byte(trans.data[i]);
      		default : $display("Master BFM: Got NOP transfer");  
      	      endcase // case(trans.read_write	   
	   end // for loop      
	 begin
	    @bus_monitor.reset_started;
	    
	 end
      join_any
      disable fork;
      
      dut_if.sig_data_out <= 8'bz;
      //dut_if.sig_bip <= 1'bz;
   endtask: drive_data_phase

   
   // Handle one byte of transfer
   task read_byte(output bit [7:0] data);

      dut_if.sig_data_out <= 8'bz;
      fork
	 @bus_monitor.data_valid;
	 begin
	    @bus_monitor.reset_started;
	 end
	 ///	 @error_asserted;
      join_any
      disable fork;

      data = dut_if.sig_data;
   endtask: read_byte


   // Handle write transfer
   task write_byte(input bit[7:0] d);      
      dut_if.sig_data_out  = d;
      fork
	 @bus_monitor.data_valid;
	 begin
	    @bus_monitor.reset_started;
	 end
	 ///	 @error_asserted;
      join_any
      disable fork;
      
   endtask: write_byte


   task drive_size(input int size);
      case (size)
     	1: dut_if.sig_size <=  2'b00;
     	2: dut_if.sig_size <=  2'b01;
     	4: dut_if.sig_size <=  2'b10;
     	8: dut_if.sig_size <=  2'b11;
      endcase
   endtask: drive_size
   
   // Drive the read/write dut_if.signals according to transfer type
   task drive_read_write(input int trans_rw);   
      case (trans_rw)
        0  : begin	   	   
           dut_if.sig_read <= 0; 
	   dut_if.sig_write <= 0;
        end
	
        1 : begin
	   dut_if.rw = 1;
           dut_if.sig_read <= 1; 
	   dut_if.sig_write <= 0;
        end
	
        2 : begin
	   dut_if.rw = 2;
           dut_if.sig_read <= 0; 
	   dut_if.sig_write <= 1;
        end
      endcase
   endtask: drive_read_write


   
   // drive_transaction
   // Transaction can be of 1, 2, 4 or 8 bytes. Transaction struct contains 
   // 8 bytes. 
   // The 'size' field indciating how many of them to send to the DUT
   
   //   task drive_transaction(xbus_simple_trans trans );
   task drive_transaction(inout xbus_simple_trans trans );
      $display("%d Master BFM %d: drive_transactions to %h, after %d ", 
	       $time, master_id, trans.address, trans.transmit_delay);
      
      fork
	 begin
	    if (trans.transmit_delay > 0)
     	      begin
		 repeat(trans.transmit_delay)
		   @(posedge dut_if.sig_clock);
     	      end
	 
	    arbitrate_for_bus();
	    drive_address_phase(trans);
	    drive_data_phase(trans);
	    dut_if.sig_bip <= 1'bz;
	    @(posedge dut_if.sig_clock);
	 end
	 begin
	    @bus_monitor.reset_started;
	 end
      join_any
      disable fork;

   endtask : drive_transaction 

endinterface : xbus_master_bfm_interface



`endif // XBUS_MASTER_BFM_INTERFACE__SV