
`ifndef XSERIAL_AGENT_INTERFACE__SV
`define XSERIAL_AGENT_INTERFACE__SV

interface xserial_agent_interface (interface dut_if );
	
event reset_asserted;
event reset_deasserted;


always @(posedge dut_if.sig_reset or negedge dut_if.sig_reset)
  begin
     if(dut_if.sig_reset)
       begin
	  ->reset_asserted;
       end 
     else	if (!dut_if.sig_reset)
       begin
	  ->reset_deasserted;
       end
end


task drive_clock_t(inout time tx_clock_period);  
fork
 	begin
  force   dut_if.sig_clock = 1;
     #(tx_clock_period/2);
force	dut_if.sig_clock = 0;
    #(tx_clock_period-(tx_clock_period/2));
 	end
 	begin
 		@(posedge dut_if.sig_reset);
 	end
join_any
 disable fork;
endtask : drive_clock_t





endinterface : xserial_agent_interface

`endif // XSERIAL_AGENT_INTERFACE__SV
