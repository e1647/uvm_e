/*------------------------------------------------------------------------- 
File name   : xserial_agent_h.e
Title       : Agent unit public interface
Project     : XSerial UVC
Created     : 2008
Description : This file declares the public interface of the agent unit.
Notes       : Because the agent handles both the TX and RX parts of a link,
            : the 'has_tx_path' and 'has_rx_path' fields are used to
            : sub-type the agent so that the TX and RX paths can be
            : separately disabled. 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
  All rights reserved worldwide
------------------------------------------------------------------------*/ 

<'

package cdn_xserial;


-- This unit represents the UVCs main agent. An agent handles one
-- bidirectional XSerial link.
unit xserial_agent_u like uvm_agent {
    tf_testflow_unit;
    
    has_reset : bool;
	keep soft has_reset == TRUE;

    // This unit, and all other units under it, are part of the 
    // XSERIAL_TF domain
    keep soft tf_domain == XSERIAL_TF;

    -- This field holds the logical name of the UVC instance this agent is
    -- contained in
    name : xserial_env_name_t;
        
     
    -- This field controls the active level of the RESET signal. 
    -- By default, the reset is active high, but by constraining this 
    -- field to 0, it can be set to active low.
    reset_active_level : bit;
        keep soft reset_active_level == 1;
     
    -- This field determines what reset state the UVC starts in at the
    -- beginning of a test. By default, the UVC assumes that reset is
    -- asserted at the start of a test. The reset_asserted field goes to 
    -- FALSE at the first de-assertion of the reset signal. 
    reset_asserted : bool;
        keep soft reset_asserted == TRUE;
    
    keep soft active_passive == ACTIVE;
        

    -- If this field is TRUE then the agent does protocol checking on the
    -- tx_data signal.
    check_tx_protocol : bool;
        keep soft check_tx_protocol == TRUE;

    -- If this field is TRUE then the agent does protocol checking on the
    -- rx_data signal.
    check_rx_protocol : bool;
        keep soft check_rx_protocol == TRUE;

    -- This field controls whether coverage information should be 
    -- collected for this agent
    has_coverage : bool;
        keep soft has_coverage == TRUE;
    

    -- This field controls the period of the TX clock in simulator time
    -- units. If this field is 0, then the UVC does not generate the clock.
    -- Note that this field is only used if the agent is ACTIVE and has a
    -- tx path. It is recommended that this field be constrained using 
    -- physical time units
    -- e.g.: keep tx_clock_period == 20 ns; This ensures that there is no
    -- dependency on the simulator time resolution.
    tx_clock_period : time;
        keep soft tx_clock_period == 0;
        
    
    -- This field is set to the frame just transmitted just before the
    -- tx_frame_done event is emitted.
    !tx_frame : MONITOR xserial_frame_s;
    
    -- This field is set to the frame just received just before the
    -- rx_frame_done event is emitted.
    !rx_frame : MONITOR xserial_frame_s;
    
    -- This event gets emitted each time a frame is transmitted.
    event tx_frame_done;
    
    -- This event gets emitted each time a frame is transmitted.
    event rx_frame_done;
    
    -- This event gets emitted when reset is asserted.
    event reset_start;
    
    -- This event gets emitted when reset is de-asserted. 
    event reset_end;

    -- This field is used to sub-type the agent for when the TX path is
    -- enabled.
    const has_tx_path : bool;
       keep soft has_tx_path;

    -- This field is used to sub-type the agent for when the RX path is
    -- enabled.
    const has_rx_path : bool;
       keep soft has_rx_path;
}; -- unit xserial_agent_u

extend xserial_monitor_u {
    -- This field is a back-pointer to the agent that contains the monitor.
    !agent : xserial_agent_u;

}; -- extend xserial_monitor_u


extend xserial_bfm_u {
    -- This field is a back-pointer to the agent that contains the BFM.
    !agent : xserial_agent_u;

}; -- extend xserial_bfm_u


extend has_tx_path xserial_agent_u {
		
    event tf_phase_clock is only @sys.any;
    -- This field is the instance of the monitor for the transmit direction.
    -- It only exists if the TX direction is enabled for this agent.
    tx_monitor : TX xserial_monitor_u is instance;
        keep tx_monitor.has_protocol_checker == 
                        read_only(check_tx_protocol);
        keep tx_monitor.has_coverage == has_coverage;
        keep tx_monitor.agent_name == name;
    
    connect_pointers() is also {
        tx_monitor.agent = me;
    };

}; -- extend has_tx_path xserial_agent_u


extend has_rx_path xserial_agent_u {
        
    -- This field is the instance of the monitor for the receive direction.
    -- It only exists if the RX direction is enabled for this agent.
     rx_monitor : RX xserial_monitor_u is instance;
        keep rx_monitor.has_protocol_checker ==
                         read_only(check_rx_protocol);
        keep rx_monitor.has_coverage == has_coverage;
        keep rx_monitor.agent_name == name;

    connect_pointers() is also {
        rx_monitor.agent = me;
    };

    
}; -- extend has_rx_path xserial_agent_u


-- If in ACTIVE mode with TX path enabled, then add a TX BFM and a
-- TX sequence driver.
// Method to be used to call the Interface
method_type drive_clock_if( tx_clock_period:time) @sys.any;

extend ACTIVE has_tx_path xserial_agent_u {
	
    drive_clock_if : out method_port of drive_clock_if is instance;
    keep bind(drive_clock_if, external);
    keep soft drive_clock_if.hdl_path() == "xserial_agent_if.drive_clock_t";
    
    -- This field is the instance of the transmit BFM. It only exists if the
    -- TX direction is enabled for this agent and the agent is ACTIVE.
    tx_bfm : xserial_bfm_u is instance;
        keep tx_bfm.driver == read_only(tx_driver);
        keep tx_bfm.tx_monitor == read_only(tx_monitor);

    connect_pointers() is also {
        tx_bfm.agent = me;
    };
      
    -- This field is the instance of the transmit sequence driver. It only
    -- exists if the TX direction is enabled for this agent and the agent is
    -- ACTIVE.
    tx_driver : xserial_driver_u is instance;
        keep tx_driver.name == read_only(name);
        
}; -- extend ACTIVE has_tx_path xserial_agent_u

// Interface to the (Verilog) Interface
method_type set_reverse_monitor_if()@sys.any;
-- If both monitors are present, make them aware of each other.
extend has_rx_path has_tx_path xserial_agent_u {
	
    set_tx_reverse_monitor_if : out method_port of set_reverse_monitor_if is instance;
    keep bind(set_tx_reverse_monitor_if, external);
    set_rx_reverse_monitor_if : out method_port of set_reverse_monitor_if is instance;
    keep bind(set_rx_reverse_monitor_if, external);
    
    connect_pointers() is also {
        tx_monitor.reverse_monitor = rx_monitor;
        rx_monitor.reverse_monitor = tx_monitor;
        
    }; 
    
    run() is also{

    	start set_tx_reverse_monitor_if$();
    	start set_rx_reverse_monitor_if$();   	
    };
 
}; -- extend has_rx_path has_tx_path xserial_agent_u


-- If agent is in ACTIVE mode and both paths are enabled, then the Tx BFM 
-- needs to know where the Rx monitor is so it can check on the current
-- state of flow control
extend ACTIVE has_rx_path has_tx_path xserial_agent_u {

    keep tx_bfm.rx_monitor == read_only(rx_monitor);
    
}; -- extend ACTIVE has_rx_path has_tx_path xserial_agent_u


// CONFIGURATION:
// --------------

// the macro instantiates unit xserial_agent_config_u and struct 
// xserial_agent_config_params, in xserial_agent_u.
// if they have no been defined earlier - also defines them
// In this example, xserial_agent_config_u xserial_agent_config_params have
// not been defined earlier, so will be defiend by the uvm_build_config

uvm_build_config agent xserial_agent_u xserial_agent_config_u xserial_agent_config_params;


// parameters to user, for changing configuration during the run
extend xserial_agent_config_params {
    mode : xserial_mode_t;
};


extend has_reset xserial_agent_u {
	
	
    -- Hook up the reset_start and reset_end events to the signal in
    -- the DUT.

    reset_asserted_iep : in event_port is instance;
    keep bind(reset_asserted_iep, external);
    keep reset_asserted_iep.hdl_path() == "xserial_agent_if.reset_asserted";
    
    reset_deasserted_iep : in event_port is instance;
    keep bind(reset_deasserted_iep, external);
    keep reset_deasserted_iep.hdl_path() == "xserial_agent_if.reset_deasserted";

    
   event reset_asserted_e is @reset_asserted_iep$;
   event reset_deasserted_e is @reset_deasserted_iep$;
};
'>

