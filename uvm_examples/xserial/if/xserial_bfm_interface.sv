`ifndef XSERIAL_BFM_INTERFACE__SV
`define XSERIAL_BFM_INTERFACE__SV

interface xserial_bfm_interface (interface dut_if);

import xserial_defines_pkg::*;


int i=0;
event end_drive_frame;
//`ifndef TB_XCORE__SV
task init_bfm();
   fork
      begin
	 //ensure TX_DATA is driven inactive during and just after reset.
	 dut_if.sig_data = 1;
      end
      begin
	 @(posedge dut_if.sig_reset);
      end
   join_any
   disable fork;
   endtask : init_bfm


task drive_tx_frame(xserial_simple_frame frame);

   fork
      begin
	 
	 @(posedge dut_if.sig_clock);
	 #1;
	 dut_if.sig_data = frame.start_bit;
	 
	 for( i=0;i<$size(frame.payload);i++)
	   begin
	      @(posedge dut_if.sig_clock);
	      #1;	
	      dut_if.sig_data = frame.payload [i];
	   end


	 @(posedge dut_if.sig_clock);
	 #1;

	 dut_if.sig_data = frame.parity;
	 
	 @(posedge dut_if.sig_clock);
	 #1;
	 dut_if.sig_data = frame.stop_bit;
	 
	 //Make sure data goes high again even if stop bit is corrupted.

	 @(posedge dut_if.sig_clock);
	 dut_if.sig_data = 1;
	 ->end_drive_frame;
      end
      begin
 	 @(posedge dut_if.sig_reset);
      end
   join_any
   disable fork;
   endtask : drive_tx_frame

//`endif //TB_XCORE__SV


   task do_extra_reset();
      fork
 	 begin
	    #100us;
	    force   dut_if.sig_reset = 1;
	    #5;
	    release  dut_if.sig_reset ;
	 end
 	 begin
 	    @(posedge dut_if.sig_reset);
 	 end
      join_any
      disable fork;
      endtask : do_extra_reset


endinterface : xserial_bfm_interface

`endif // XSERIAL_BFM_INTERFACE__SV