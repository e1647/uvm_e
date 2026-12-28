/*------------------------------------------------------------------------- 
File name   : xbus_monitor_interface.sv
Title       : Monitor
Project     : XBus UVC
Created     : 2015
Description : 
            : .
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 

`ifndef XBUS_MONITOR_INTERFACE_SV
`define XBUS_MONITOR_INTERFACE__SV

interface xbus_monitor_interface (interface dut_if );

   // For now - Maximum 2 addresses areas
   parameter integer addresses0  = 0;
   parameter integer addresses1  = 16'h7fff;
   
  
   // events 
   event normal_address_phase;  
   event reset_started;
   event reset_ended;
   event data_valid;
   event tmp_data_valid;
   event address_phase;
   event data_phase;
   event nop_cycle;
   event data_end;
   event tmp_data_end;
   event data_start;
   event arbitration_phase;
   event wait_state;
   event error_asserted;
   event transfer_end;
   bit end_monitor_address_phase; 
    
   // current transfer index
   int  g_i = 0;
   int count = 0;
 
   import xbus_defines_pkg::*;

   xbus_simple_trans cur_trans;
   xbus_simple_resp  cur_resp;


   // Events
   genvar req_i;
   for (req_i=0; req_i < dut_if.num_of_masters; req_i++)
     always @(posedge dut_if.sig_request[req_i])
       @(posedge dut_if.sig_clock) ->arbitration_phase;
   
   
  
   
   
   always @(posedge dut_if.sig_clock)
     begin
 	if((dut_if.sig_read ==1) || (dut_if.sig_write ==1)) ->normal_address_phase;
     end


   always @(posedge dut_if.sig_error)
     begin
   	@(posedge dut_if.sig_clock);
   	->error_asserted;
     end

   always @(negedge dut_if.sig_clock)
     begin
	if(dut_if.sig_wait == 0)
	  begin
	     ->tmp_data_valid;	
	  end
     end // always @ (posedge dut_if.sig_clock)
   
   always @(arbitration_phase)
     begin
  	for (int i= 0;i<dut_if.num_of_masters;i++)
  	  begin
  	     if(dut_if.sig_grant[i])
  	       begin
  		  count++;
  		  @(posedge dut_if.sig_clock);
  		  count=0;
  		  
  	       end
  	  end
     end 
   
   always @(tmp_data_valid)
     begin
     @(posedge dut_if.sig_clock)
        #0 ->data_valid;
     end
    // Event detects the start of reset
   always @(posedge dut_if.sig_reset)
     @(posedge dut_if.sig_clock)   ->reset_started;

    // Event detects the end of reset
   always @(negedge dut_if.sig_reset)
     @(posedge dut_if.sig_clock)   ->reset_ended;
   
   // Address phase triggered one cycle after xbus_start
   always @(posedge dut_if.sig_start)
     @(posedge dut_if.sig_clock)  ->address_phase; 
   
   // Nop cycle
   always @(address_phase)
     if((dut_if.sig_read == 0) && (dut_if.sig_write == 0))
       ->nop_cycle;

   // This event is emitted at the rising edge of clock at the end of the
   // first cycle of Data Phase.
   always @(normal_address_phase)
     begin	
  	@(posedge dut_if.sig_clock);	
  	->data_start;
     end

   // This event is emitted each time a wait state is inserted on the bus.
   always @(posedge dut_if.sig_clock)
     if (dut_if.sig_wait == 1) ->wait_state;
   
   
   always @(arbitration_phase)
     monitor_arbitration_phase();
   
   always @(normal_address_phase)
     monitor_address_phase();
   
   always @(wait_state)
     monitor_wait_states();
   
   always @(data_valid)
   begin
     monitor_data_byte();
   end
   
   always @(error_asserted)
     handle_error();

   function int get_size();
      int size;
      case (dut_if.sig_size)
       	2'b00: size = 1;
       	2'b01: size = 2;
       	2'b10: size = 4;
       	2'b11: size = 8;
      endcase // case(dut_if.sig_size)
      
      return size;
   endfunction: get_size
      
   // get_read_write()
   function int get_read_write();
      int rw;
      case ({dut_if.sig_read,dut_if.sig_write})
     	2'b00 : rw = 0;
     	2'b10 : rw = 1;
     	2'b01 : rw = 2;
      endcase // case({dut_if.sig_read,dut_if.sig_write})

      
      return rw;
   endfunction: get_read_write
   
   
   // monitor_arbitration_phase()
   function void monitor_arbitration_phase();
      bit granted;
      
      // find the granted master ID by finding the set bit
      for (int master=0; master < dut_if.num_of_masters; master++) begin
	 granted = dut_if.sig_grant[master];
	 if (granted == 1) begin
	    cur_trans.master_id = master;
	    break;
	 end
      end      
      
   endfunction: monitor_arbitration_phase

   
   // monitor_address_phase()
   function void monitor_address_phase();
      cur_trans.address = dut_if.sig_addr;
      cur_trans.size = get_size();
      cur_trans.read_write = get_read_write();
     
      if (cur_trans.address >  addresses1 )
	 cur_trans.slave_id = 1;
      else
	 cur_trans.slave_id = 0;
	 end_monitor_address_phase=1;
   endfunction: monitor_address_phase


   function void monitor_wait_states();
      cur_resp.wait_states[g_i]++;
   endfunction: monitor_wait_states

      
   function void handle_error();
      //cur_resp.error_pos =  g_i;
   endfunction 
      
   
   // monitor_data_byte()
   task monitor_data_byte();
      //      cur_trans.data[g_i] = dut_if.sig_data_out;      
      cur_trans.data[g_i] = dut_if.sig_data;      
      
      if ((g_i == cur_trans.size - 1) || (dut_if.sig_error == 1)) begin	
      	 
         handle_transfer_end();
      end
      else begin
	 g_i += 1;
      	 cur_resp.wait_states[g_i] = 0;
      end

   endtask: monitor_data_byte

   
   // handle_transfer_end() 
   task handle_transfer_end();
     if(end_monitor_address_phase==1)      
      -> transfer_end;
      end_monitor_address_phase=0;
      g_i = 0;
      #0;
   endtask: handle_transfer_end


   //
   // Tasks to be called from the upper layer
   //
   
   // get_cur_transfer
   //
   task get_cur_transfer(inout xbus_simple_trans trans);      
      trans = cur_trans;
   endtask : get_cur_transfer
   
   
  	


//Start must not be asserted during Address Phase
//(Spec section 3)							
no_start_during_address : assert property(@(normal_address_phase) 
	disable iff(dut_if.sig_reset) (1==1 |-> (!dut_if.sig_start)))
      //true(smp.sig_start$ == 0) @normal_address_phase 
      else $error("ERR_START_DURING_ADDRESS_PHASE\n\
                       Start was asserted during Address Phase");
    							

//Start must not be asserted during Data Phase
//(Spec section 3)							
no_start_during_data : assert property(@(data_phase) 
	disable iff(dut_if.sig_reset) (1==1 |-> (!dut_if.sig_start)))
      //true(smp.sig_start$ == 0) @data_phase 
      else $error("ERR_START_DURING_DATA_PHASE\n\
                       Start was asserted during Data Phase");




//Only one gnt line may be asserted at a time
//(Spec section 3)
multiple_gnt : assert property (@(arbitration_phase)
      //true(msmps.count(.sig_grant$ == 1) <= 1) @arbitration_phase
      disable iff(dut_if.sig_reset) (1==1 |-> (count<=1)))
        else $error("ERR_MULTIPLE_GNTS\n\
                       Multiple gnt signals were asserted together");
 
//Read and Write must not be asserted together
read_and_write : assert property (@(normal_address_phase)
       disable iff(dut_if.sig_reset) (1==1 |->  ((dut_if.sig_read != 1) || (dut_if.sig_write!= 1))))
//      true( (smp.sig_read.get_mvl() != MVL_1) or
//            (smp.sig_write.get_mvl() != MVL_1)) @normal_address_phase

        else $error("ERR_READ_AND_WRITE\n\
                       Both read and write signals were asserted together");

//Address must not be X or Z during Address Phase
//(Spec section 4)
address_xz : assert property (@(normal_address_phase)
       disable iff(dut_if.sig_reset)( 1==1 |-> !$isunknown(dut_if.sig_addr)))
     // (!smp.sig_addr.has_x() && !smp.sig_addr.has_z())
        else $error("ERR_ADDR_XZ\n\
                       \Address went to X or Z during Address Phase");
                       
//Size must not be X or Z during Address Phase
//(Spec section 4)
size_xz: assert property (@(normal_address_phase)
      disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_size)))
     // true(!smp.sig_size.has_x() and !smp.sig_size.has_z()) 
        else $error("ERR_SIZE_XZ\n\
                       \Size went to X or Z during Address Phase");
                       
//Read must not be X or Z during Address Phase
//(Spec section 4)
 read_xz : assert property(@(normal_address_phase)
      disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_read)))
      //true(!smp.sig_read.has_x() and !smp.sig_read.has_z()) 
        else $error("ERR_READ_XZ\n",
                       "Read went to X or Z during Address Phase");
                       
//Write must not be X or Z during Address Phase
//(Spec section 4)
write_xz : assert property (@(normal_address_phase)
      disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_write)))
     // true(!smp.sig_write.has_x() and !smp.sig_write.has_z()) @normal_address_phase
        else $error("ERR_WRITE_XZ\n\
                      Write went to X or Z during Address Phase");
                       
//Bip must not be X or Z during Data Phase
//(Spec section 5)
bip_xz : assert property (@(data_phase)
	  disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_bip)))
      //true(!smp.sig_bip.has_x() and !smp.sig_bip.has_z()) @data_phase
        else $error("ERR_BIP_XZ\n\
                      Bip went to X or Z during Data Phase");
                           
//Wait must not be X or Z during Data Phase
//(Spec section 5)
wait_xz : assert property (@(data_phase)
      disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_wait)))
      //true(!smp.sig_wait.has_x() and !smp.sig_wait.has_z()) @data_phase
        else $error("ERR_WAIT_XZ\n\
                      Wait went to X or Z during Data Phase");

//Error must not be X or Z during Data Phase
//(Spec section 5)
error_xz : assert property (@(data_phase)
      disable iff(dut_if.sig_reset) (1==1 |-> !$isunknown(dut_if.sig_error)))
     // true(!smp.sig_error.has_x() and !smp.sig_error.has_z()) @data_phase
        else $error("ERR_ERROR_XZ\n\
                       Error went to X or Z during Data Phase");
                    

//
//Data must be valid when wait is de-asserted during the data 
//phase of a read.
read_data_xz : assert property  (@(data_valid)
      disable iff(dut_if.sig_reset) (1==1 |-> 
      ((!$isunknown(dut_if.sig_data)) or (dut_if.sig_error==1) or (cur_trans.read_write != 0)))) 
        else $error("ERR_READ_DATA_XZ\n\
                       Data went to X or Z while wait was low during read");

//Data must be valid throughout the data phase of a write.
write_data_xz : assert property (@(data_phase)
     disable iff(dut_if.sig_reset) (1==1 |-> 
     ((!$isunknown(dut_if.sig_data)) or (cur_trans.read_write != 1)))) 
        else $error("ERR_WRITE_DATA_XZ\n\
                      Data went to X or Z during Data Phase of write"); 
    
  

   
endinterface : xbus_monitor_interface

`endif // XBUS_MONITOR_INTERFACE__S