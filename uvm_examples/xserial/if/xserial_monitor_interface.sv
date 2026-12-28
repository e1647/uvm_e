
`ifndef XSERIAL_MONITOR_INTERFACE__SV
`define XSERIAL_MONITOR_INTERFACE__SV


interface xserial_monitor_interface (interface dut_if );
	
import xserial_defines_pkg::*;

xserial_simple_frame cur_frame;

bit ready;
bit reverse_monitor;

event frame_start;
event frame_end;

event unqualified_clock_rise;
event unqualified_clock_fall;
event clock_rise;
event clock_fall;
event frame_halted_del;
event frame_halted;
bit message_frame_ended;
bit frame_start_halted;
bit[11:0] array;
int i;
int result;

   
//These are the qualified clock events


always @(posedge dut_if.sig_clock or negedge dut_if.sig_clock)
begin
   if(dut_if.sig_clock)
     begin
	->unqualified_clock_rise;
     end	
end



task do_frame(inout xserial_simple_frame frame);
fork
   begin	
      cur_frame.start_bit = dut_if.sig_data;
      
      for(i=0;i<12;i++)
	begin
	   @(posedge dut_if.sig_clock);
	   array[i]=dut_if.sig_data;
	end
      cur_frame.payload=array;
      
      @(posedge dut_if.sig_clock);
      cur_frame.parity = dut_if.sig_data;

      @(posedge dut_if.sig_clock);
      cur_frame.stop_bit = dut_if.sig_data;
      frame = cur_frame;

      ->frame_end;

   end
   begin
      @(posedge dut_if.sig_reset);
   end
join_any
   disable fork;
   endtask : do_frame


//
////wait for start bit
task wait_frame_start(inout int result);
fork
   begin
      while (dut_if.sig_data == 1)
	begin
           @(posedge dut_if.sig_clock);
           result += 1;
	end
      
      ->frame_start;
   end
   begin
      @(posedge dut_if.sig_reset);
   end
join_any
 disable fork;		
endtask :wait_frame_start
//	
//move the collect frame to E 	


task set_reverse_monitor();
fork
	 begin
reverse_monitor=1;
   end
 	begin
 		@(posedge dut_if.sig_reset);
 	end
join_any
 disable fork;	
endtask : set_reverse_monitor



task set_ready (bit ready);
fork
   begin
	ready = ready;
   end
 	begin
 		@(posedge dut_if.sig_reset);
 	end
join_any
 disable fork;
endtask : set_ready

always @(negedge dut_if.sig_clock)
begin
	if((reverse_monitor==1) && (ready==0))
		->frame_halted;
end

always @(frame_halted)
begin
	@(posedge dut_if.sig_clock);
	->frame_halted_del;
end

always @(frame_halted_del)
begin
	@frame_start;
	@frame_halted;
	frame_start_halted=1;
	@(posedge dut_if.sig_clock);
	frame_start_halted=0;
end

always @(frame_end)
begin
   if(cur_frame.payload[3:2]==1)
     message_frame_ended=1;
   @(posedge dut_if.sig_clock);
   message_frame_ended=0;
end

   //TODO - add dependency on has_protocol_checker field
   exp_send_while_not_ready:assert property (
					     //disable iff(!has_protocol_checker)
					     @frame_end 1==1|->(! frame_start_halted) or message_frame_ended)
     else $error("Non-message frame sent while remote device ",
                 "was not ready");
   
   
endinterface : xserial_monitor_interface

`endif // XSERIAL_MONITOR_INTERFACE__SV
