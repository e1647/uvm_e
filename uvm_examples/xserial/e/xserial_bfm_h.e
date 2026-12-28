/*------------------------------------------------------------------------- 
File name   : xserial_bfm_h.e
Title       : XSerial BFM public interface
Project     : XSerial UVC
Created     : 2008
Description : This file declares the public interface of the BFM unit. 
Notes       : There is no RX BFM because the RX link direction contains no
            : signals that the UVC can drive. As such, the entire RX path
            : functionality is contained in the RX monitor and the UVC does
            : not need either an RX BFM or an RX sequence driver.
            :
            : The BFM depends on the functionality of the RX and TX
            : monitors.
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
  All rights reserved worldwide
-------------------------------------------------------------------------*/ 

<'

package cdn_xserial;


-- This unit is the BFM used for the transmit direction (i.e. sending data
-- from the UVC to the DUT).
//method_type reset_device_if(reset_length  : int)@sys.any;

// Method to be used to call the Interface
method_type drive_frame_to_if(frame : xserial_simple_frame) @sys.any;
//Method to be used to call the Interface for boot
method_type init_bfm_if() @sys.any;

method_type do_extra_reset() @sys.any;

unit xserial_bfm_u like uvm_bfm {
    tf_testflow_unit;
    
	drive_tx_frame_to_if : out method_port of drive_frame_to_if is instance;
	keep bind (drive_tx_frame_to_if, external);
	keep soft drive_tx_frame_to_if.hdl_path() == "drive_tx_frame";
   
	end_drive_frame_iep : in event_port is instance;
      keep bind(end_drive_frame_iep, external);
      keep end_drive_frame_iep.hdl_path() == "end_drive_frame";
      
      event end_drive_frame is @end_drive_frame_iep$;
      
    
    // Getting items from the Interface for boot sig_data 
    init_bfm_if : out method_port of init_bfm_if is instance;
    keep bind (init_bfm_if, external);
    keep soft init_bfm_if.hdl_path() == "init_bfm";

    
    event tf_phase_clock is only @sys.any;
    
    -- This field is a pointer to the TX monitor.
    tx_monitor : xserial_monitor_u;
    
    -- This field is a pointer to the RX monitor (or NULL if the RX path is
    -- disabled).
    rx_monitor : xserial_monitor_u;
        keep soft rx_monitor == NULL;

    -- This field is a pointer to the sequence driver.
    driver : xserial_driver_u;
    

}; -- unit xserial_bfm_u


'>


