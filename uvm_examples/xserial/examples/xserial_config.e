/*------------------------------------------------------------------------- 
File name   : xserial_config.e
Title       : XSerial UVC example config file
Project     : XSerial UVC
Created     : 2008
Description : Provides XSerial UVC configuration that is common to all test
            : cases.
Notes       : The DUT for this demonstration verification environment is
            : a 3 input, 3 output router. See the EXAMPLES_README file
            : for more info.
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
  All rights reserved worldwide
-------------------------------------------------------------------------*/ 

<'

-- Import the XSerial UVC
import xserial/e/xserial_top;

import xserial/e/xserial_port_config;

-- Create a logical name for each UVC instance. 
extend xserial_env_name_t : [XSERIAL_A, XSERIAL_B, XSERIAL_C];

-- Instantiate the UVC instances under sys.
extend sys {
    xserial_evcs[3] : list of xserial_env_u is instance;
    keep for each in xserial_evcs {
        index == 0 => it is a XSERIAL_A xserial_env_u;
        index == 1 => it is a XSERIAL_B xserial_env_u;
        index == 2 => it is a XSERIAL_C xserial_env_u;
    };
};

-- There are only three destination ports on the router
extend xserial_frame_payload_s {
    keep destination in [0..2];
}; -- extend xserial_frame_payload_s

-- Configure each UVC instance. This section sets up how the UVC accesses
-- signals in the DUT.

extend XSERIAL_A xserial_env_u {
    keep hdl_path() == "xserial_evc_demo";
    
};

extend XSERIAL_B xserial_env_u {
    keep hdl_path() == "xserial_evc_demo";
   
};

extend XSERIAL_C xserial_env_u {
    keep hdl_path() == "xserial_evc_demo";
    
};


extend XSERIAL_A xserial_agent_u {
    -- UVC does not drive clock
    keep tx_clock_period == 0;
    -- These are the signal names for this agent
//     keep  reset_device_if.hdl_path() == "xserial_if.reset_device";
    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.hdl_path()=="xserial_bfm_if0";
    keep me.as_a(has_tx_path xserial_agent_u).tx_monitor.hdl_path()=="xserial_tx_monitor_if0";
    keep me.as_a(has_rx_path xserial_agent_u).rx_monitor.hdl_path()=="xserial_rx_monitor_if0";
//     keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.init_bfm_if.hdl_path()		   =="xserial_bfm_if0.init_bfm";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.drive_tx_frame_to_if.hdl_path()=="xserial_bfm_if0.drive_tx_frame";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.end_drive_frame_iep.hdl_path()=="xserial_bfm_if0.end_drive_frame";
    //re 
keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_rx_reverse_monitor_if.hdl_path()=="xserial_rx_monitor_if0.set_reverse_monitor";
keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_tx_reverse_monitor_if.hdl_path()=="xserial_tx_monitor_if0.set_reverse_monitor";


    //    keep sig_tx_clock.hdl_path() == "clock";
//    keep sig_tx_data.hdl_path()  == "port_a_in_data";
//    keep sig_rx_clock.hdl_path() == "clock";
//    keep sig_rx_data.hdl_path()  == "port_a_out_data";
//    keep sig_reset.hdl_path()    == "reset";
    keep reset_active_level      == 1;
};

extend XSERIAL_B xserial_agent_u {
    -- UVC does not drive clock
    keep tx_clock_period == 0;
    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.hdl_path()=="xserial_bfm_if1";
    keep me.as_a(has_tx_path xserial_agent_u).tx_monitor.hdl_path()=="xserial_tx_monitor_if1";
    keep me.as_a(has_rx_path xserial_agent_u).rx_monitor.hdl_path()=="xserial_rx_monitor_if1";
//     keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.init_bfm_if.hdl_path()		   =="xserial_bfm_if1.init_bfm";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.drive_tx_frame_to_if.hdl_path()=="xserial_bfm_if1.drive_tx_frame";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.end_drive_frame_iep.hdl_path()=="xserial_bfm_if1.end_drive_frame";  
    //re    
keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_rx_reverse_monitor_if.hdl_path()=="xserial_rx_monitor_if1.set_reverse_monitor";
keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_tx_reverse_monitor_if.hdl_path()=="xserial_tx_monitor_if1.set_reverse_monitor";
    -- These are the signal names for this agent
//    keep sig_tx_clock.hdl_path() == "clock";
//    keep sig_tx_data.hdl_path()  == "port_b_in_data";
//    keep sig_rx_clock.hdl_path() == "clock";
//    keep sig_rx_data.hdl_path()  == "port_b_out_data";
//    keep sig_reset.hdl_path()    == "reset";
    keep reset_active_level      == 1;
};

extend XSERIAL_C xserial_agent_u {
    -- UVC does not drive clock
	
	
	keep tx_clock_period == 0;
    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.hdl_path()=="xserial_bfm_if2";
    keep me.as_a(has_tx_path xserial_agent_u).tx_monitor.hdl_path()=="xserial_tx_monitor_if2";
    keep me.as_a(has_rx_path xserial_agent_u).rx_monitor.hdl_path()=="xserial_rx_monitor_if2";
//     keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.init_bfm_if.hdl_path()		   =="xserial_bfm_if2.init_bfm";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.drive_tx_frame_to_if.hdl_path()=="xserial_bfm_if2.drive_tx_frame";
//    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.end_drive_frame_iep.hdl_path()=="xserial_bfm_if2.end_drive_frame"; 
    //re 
    keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_rx_reverse_monitor_if.hdl_path()=="xserial_rx_monitor_if2.set_reverse_monitor";
    keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_tx_reverse_monitor_if.hdl_path()=="xserial_tx_monitor_if2.set_reverse_monitor";
    
    -- These are the signal names for this agent
//    keep sig_tx_clock.hdl_path() == "clock";
//    keep sig_tx_data.hdl_path()  == "port_c_in_data";
//    keep sig_rx_clock.hdl_path() == "clock";
//    keep sig_rx_data.hdl_path()  == "port_c_out_data";
//    keep sig_reset.hdl_path()    == "reset";
    keep reset_active_level      == 1;
};


-- Turn on logging for all agents. Use env name for log filenames.
extend xserial_monitor_u {
    post_generate() is also {
        log_filename = append(agent_name, "_", direction);
    };
}; 



'>

<'
extend sys {
    init() is also {
        // Use a performance enhancement feature
        set_config(simulation, enable_ports_unification, TRUE);   
    };
};
'>
