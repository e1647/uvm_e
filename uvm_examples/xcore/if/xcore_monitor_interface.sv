
`ifndef XCORE_MONITOR_INTERFACE__SV
`define XCORE_MONITOR_INTERFACE__SV

interface xcore_monitor_interface (interface dut_if);
	
event reset_deassert;

event fifo_event;	
bit [15:0]	base_address;
event sig_flow_and_sig_halt_int;
event rx_frame_start;//cover
event overflow;//cover
bit [1:0] items_in_fifo;



always @( negedge dut_if.sig_reset)
		begin
			->reset_deassert;
			base_address = (dut_if.sig_base_addr * 'h100);
		end

task return_base_address(inout bit [15:0]base_address);
base_address = base_address;
endtask


always @(posedge dut_if.sig_flow)
		begin
			->fifo_event;
//			->sig_flow_and_sig_halt_int;
		end
		
always @(fifo_event)
		begin
		@(dut_if.sig_halt_int);
			->overflow;
//			->sig_flow_and_sig_halt_int;
		end



 // Fifo state when XSerial agent transmits to XCore
covergroup  rx_frame_started_cg ()@(rx_frame_start);
	items_in_fifo : coverpoint dut_if.sig_item_count{
	bins items_in_fifo_b =([0:2]);
//	ignore_bins items_in_fifo_b=(3);
	}
endgroup



covergroup overflow_cg() @(overflow);
//	option.at_least=5;
	sig_flow_cp :coverpoint dut_if.sig_flow{
	bins sig_flow_rose =(0=>1);
	}
	sig_halt_cp :coverpoint dut_if.sig_halt_int{
	bins sig_halt_rose =(0=>1);
	}
	sig_flow_cp_sig_halt_cp : cross sig_halt_cp,sig_flow_cp;
endgroup
	
overflow_cg overflow_inst=new;
rx_frame_started_cg rx_frame_started_cg_inst=new;

initial begin
overflow_inst.sig_flow_cp_sig_halt_cp.option.at_least= 5;
end


endinterface : xcore_monitor_interface

`endif // XCORE_MONITOR_INTERFACE__SV
