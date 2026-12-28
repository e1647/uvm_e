/*------------------------------------------------------------------------- 
File name   : clock_and_reset_interface.sv
Title       : Clock & Reset
Project     : XBus UVC
Created     : 2015
Description : Interface to the Clock and the Reset
            : API:
            :   start_clock( input_clock_period, input int input_reset_delay)
            :     
            :   count_clocks(input int new_count);
            :     After new_count clock cycles - clock_cycle_count_reached
            :     reported
            :        
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 


`ifndef CLOCK_AND_RESET_INTERFACE__SV
`define CLOCK_AND_RESET_INTERFACE__SV


interface clock_and_reset_interface (input bit clk, output reg rst);

   // internal signals
   int reset_delay;
   bit during_reset;
   
   int clock_cycles_to_count;
   bit clock_cycle_count_reached=0;

   event  reset_ended;
   event  clock_count_expired;
   

   // Event detects the end of reset
   always @(negedge rst)
     @(posedge clk)   ->reset_ended;


`ifdef IXCOM_UXE
   initial $ixc_ctrl("tb_export","start_clock");
   initial $ixc_ctrl("tb_export","count_clocks");
   initial $ixc_ctrl("tb_export","get_current_cycle_count");
   //initial $export_event(clock_and_reset_agent_interface.clock_cycle_count_reached);
   initial $export_event(clock_and_reset_agent_interface.clock_count_expired);
`endif

   ///////////////////////////////////////
   // Manage clock and reset generation //
   ///////////////////////////////////////

   task start_clock(  input int input_clock_period);
      
      //if (input_clock_period != 0) begin
      //	 clock_period = input_clock_period;
      //    end
   endtask


   task reset_device( input int input_reset_delay );
      
      reset_delay  = input_reset_delay;
      #1
      during_reset = 1;
   endtask // reset_device
   
   initial begin
      during_reset = 0;
   end
     
   always @(posedge clk) begin
      if (during_reset == 1) begin
	 if (reset_delay > 0) begin	    
	    rst <= 1'b1;
	    reset_delay--;
	 end
	 else begin
	    rst <= 1'b0;
	    during_reset = 0;
	 end
      end // if (during_reset == 1) 
   end // always @ (posedge clk)
   
   /////////////////////////////////////////////////       
   // Manage counting clock cycles (for timeouts) //
   // waiting for data to flush etc.              //
   /////////////////////////////////////////////////    
   task count_clocks(input int new_count);
      // will fire the event at 1 and leave 0 for the idle state
      clock_cycles_to_count = new_count + 1;     
   endtask
   
   task get_current_cycle_count(output int cycles_counted);      
      if (clock_cycles_to_count != 0) begin
	 cycles_counted = clock_cycles_to_count - 1;
      end
      else begin
	 cycles_counted = 0;
      end     
   endtask
   
   always @(posedge clk) begin     
      if (clock_cycles_to_count != 0) begin
	 clock_cycles_to_count--;       
      end
      if (clock_cycles_to_count == 1) begin
	 ->clock_count_expired;
      end
   end
   
endinterface: clock_and_reset_interface

`endif // CLOCK_AND_RESET_INTERFACE__SV