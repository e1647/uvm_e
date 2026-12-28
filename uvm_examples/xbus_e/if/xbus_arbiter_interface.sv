/*------------------------------------------------------------------------- 
File name   : xbus_arbiter_interface.sv
Title       : Arbiter
Project     : XBus UVC
Created     : 2015
Description : 
            : .
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 
	
`ifndef XBUS_ARBITER_INTERFACE__SV
`define XBUS_ARBITER_INTERFACE__SV


interface xbus_arbiter_interface(interface dut_if);
 
import xbus_defines_pkg::*;

localparam num_of_masters = 2; 
 
int masters_req [];
 
 event arb_started;
 event arb_ended;
 event no_operation;
 event start_arbitration;
 event end_to_collect;
 event sig_grant_assert;


 int num_rand;
 int id_current_granted_master;
 int i;
 int j;
 localparam RST   = 0;
 localparam ADDR  = 1;
 localparam DATA  = 2;
 localparam START = 3;
 localparam NOP   = 4;
// localparam num_masters=2;\\jdit
 // State variable
  bit [2:0] state;
  bit flag;


 
 always @(negedge dut_if.sig_clock or posedge dut_if.sig_reset)
 	begin
 		if (dut_if.sig_reset == 1'b1)
 		begin
 			dut_if.sig_grant <= 'd0;
 		end
// 	    if (flag)
// 		begin
// 			dut_if.sig_grant <= 1'b0;
// 		end
 end
 // State machine to drive start
  always @(posedge dut_if.sig_clock or posedge dut_if.sig_reset)
  begin
    if (dut_if.sig_reset==1)
    begin
    	masters_req.delete();
      dut_if.sig_start <= 1'b0;
      state <= RST;
    end
    else
  
      begin 
      case (state)
        RST   : begin
                   dut_if.sig_start <= 1'b0;
                  state <= START;
//                  ->start_arbitration;
                end
        START : begin
//                   if(dut_if.sig_start == 1'b1)
//                   begin
//                   	flag <= 1;
//                   end
                   dut_if.sig_start <= 1'b0;
                 
                  if ( dut_if.sig_grant == 'd0)
		    begin
		    	       ->no_operation;
		    	
                      state <= NOP;
	             
		    end
                  else
                    state <= ADDR;
                end
    
        NOP   : begin
                  ->start_arbitration;
                   dut_if.sig_start <= 1'b1;
	          state <= START;
                end
        ADDR  : begin
                   dut_if.sig_start <= 1'b0;
                  state <= DATA;
                end
        DATA  : begin
                  if (( dut_if.sig_error == 1'b1) || 
                      (( dut_if.sig_bip == 1'b0) && ( dut_if.sig_wait == 1'b0)))
                  begin
                    ->start_arbitration;
                     dut_if.sig_start <= 1'b1;
                     state <= START;
                  end
                  else
                  begin
                     dut_if.sig_start <= 1'b0;
                    state <= DATA;
                  end
                end
      endcase
      end
end


always @(no_operation)
begin
   nop_state();
end

always @(start_arbitration)
begin
   drive_transfer();
end



task drive_transfer();
   fork
      begin
	 @(posedge dut_if.sig_start);
	 ->arb_started;
	 //Wait until end of arbitration phase.
	 @(posedge dut_if.sig_clock);
	 
	 @(negedge dut_if.sig_start);
	 ->arb_ended;
      end
      begin
	 @bus_monitor.reset_started;
	 
      end
   join_any
   disable fork;
      
   endtask : drive_transfer
 

always @(arb_started)
begin
	@(negedge dut_if.sig_clock);
	collecte_all_requesters();
end
 //returns a list of indices of all master that raised their request
 
   task get_all_requesters(inout int masters_req_return []);
      @(end_to_collect);
      masters_req_return=masters_req;
   endtask  : get_all_requesters
 
 
   task collecte_all_requesters();
      //dut_if.sig_request = $urandom();
      fork
	 begin
	    masters_req.delete();
	    j=0;
	    for(int i = 0;i<num_of_masters;i++)
	      begin
		 if(dut_if.sig_request [i]==1)
		   begin
		      masters_req = new[++j] (masters_req);//Extends the dynamic array masters_req, when dut_if.request==1
		      masters_req[j-1] = i;
		   end
	      end
	    if($size(masters_req)>0)
      	      ->end_to_collect;
	 end
	 begin
	    @bus_monitor.reset_started;
	    
	 end
      join_any
      disable fork;
      
 endtask : collecte_all_requesters 

 
 
 //get a number, this is the number of master that has to be granted
 task handle_arbitration(inout int num_id);
	fork
	begin
	for (int i= 0;i<num_of_masters;i++)
	begin
	   dut_if.sig_grant [i] <= 0;
	end
	dut_if.sig_grant [num_id] <= 1;
	->sig_grant_assert;
	end
	begin
	    @bus_monitor.reset_started;
	    
	 end
      join_any
      disable fork;
      	
 endtask : handle_arbitration
 
 
 //when current_granted_master == NULL
 task nop_state;
 
	dut_if.sig_size <= 0;
	dut_if.sig_addr <= 0;
	dut_if.sig_write <= 0;
	dut_if.sig_read <= 0;
	@(posedge dut_if.sig_clock)
	dut_if.sig_size <= 'z;
	dut_if.sig_addr <= 'z;
	dut_if.sig_write <= 'z;
	dut_if.sig_read <= 'z;
 endtask : nop_state
  
  
always @(sig_grant_assert)
begin
   @(negedge dut_if.sig_start);
   @(negedge dut_if.sig_clock);
   dut_if.sig_grant<=0;
end
 
task arbitration_scheme(inout int selected_master);
   fork
      begin
	 case (selected_master) 
	   0 : begin
	      id_current_granted_master=masters_req[0];
	      //select first master from the list of masters that
	      // raised their request
	      dut_if.sig_grant[id_current_granted_master] <= 1;
	      ->sig_grant_assert;
	      selected_master = id_current_granted_master;
	   end
	   
	   1 : begin
	      id_current_granted_master = masters_req[($size(masters_req))-1];
	      //select the last master from the list of masters that raised
	      //  their request
	      dut_if.sig_grant[id_current_granted_master] <= 1;
	      ->sig_grant_assert;
	      selected_master = id_current_granted_master;
	   end		
	   
	   2 : begin
	      // random master from the list of masters that raised 
	      // their requests
	      num_rand = $urandom_range(0,$size(masters_req));
	      id_current_granted_master = masters_req[num_rand];
	      dut_if.sig_grant[id_current_granted_master] <= 1;
	      ->sig_grant_assert;
	      selected_master = id_current_granted_master;
	   end			
	   
	 endcase	
      end
      begin
	 @bus_monitor.reset_started;
	 
      end
   join_any
   disable fork;
 
			
 endtask : arbitration_scheme
 
 




// States
  


   
  

endinterface : xbus_arbiter_interface

`endif // XBUS_ARBITER_INTERFACE__S


























