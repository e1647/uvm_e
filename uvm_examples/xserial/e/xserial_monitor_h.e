/*------------------------------------------------------------------------- 
File name   : xserial_monitor_h.e
Title       : XSerial monitor unit public interface
Project     : XSerial UVC
Created     : 2008
Description : The monitor unit implements a monitor for one direction of
            : traffic on an XSerial interface. This file defines the public
            : interface of the monitor unit. One instance of the monitor
            : unit is placed in the agent for each data direction. The
            : monitor is largely self-contained and stand-alone. It creates
            : instances of the MONITOR sub-type of the frame (which
            : contains additional information to the GENERIC sub-type) and
            : optionally writes information to a log file.
            : The monitor gets frames that are collected by the collector,
            : analyzes them, adds to the logs, and performs checks and 
            : coverage
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
  All rights reserved worldwide
-------------------------------------------------------------------------*/ 

<'

package cdn_xserial; 



-- Provide a message tag that can be used to direct certain message
-- actions to a log file.
extend message_tag: [XSERIAL_FILE];


-- This unit contains a monitor that is capable of monitoring traffic in 
-- one direction on an XSerial link. Two instances of this unit are 
-- required to monitor a bidirectional link.

method_type set_ready_if(ready:bit) @sys.any;
method_type wait_frame_start_if(result : int ) @sys.any;
method_type do_frame(cur_frame : xserial_simple_frame) @sys.any;

unit xserial_monitor_u like uvm_monitor {

	keep soft hdl_path()== "xserial_monitor_if";
	
	//move to Interface for if frame.payload RESUME 
	set_ready_if : out method_port of set_ready_if is instance;
	keep bind(set_ready_if, external);
	keep soft set_ready_if.hdl_path() == "set_ready";
	
	

	do_frame_if : out method_port of do_frame is instance;
	keep bind(do_frame_if, external);
	keep soft do_frame_if.hdl_path() == "do_frame";
	//wait for start bit
	wait_frame_start_if : out method_port of wait_frame_start_if is instance;
	keep bind(wait_frame_start_if, external);
	keep soft wait_frame_start_if.hdl_path() == "wait_frame_start";
	
	   
	-- Getting infomration from the collector
	frame_started_iep: in event_port is instance;
	keep bind(frame_started_iep, external);
	keep frame_started_iep.hdl_path() == "frame_start";
      
	frame_ended_iep: in event_port is instance;
	keep bind(frame_ended_iep, external);
	keep frame_ended_iep.hdl_path() == "frame_end";
	
	-- This event is emitted at the start of a frame.
	event frame_started is @frame_started_iep$;
      
	-- This event is emitted at the end of a frame.
	event frame_ended is @frame_ended_iep$;
	
	event cover_ended_frame;       
      
	-- This port passes collected frames to upper components
	-- By default - bound to empty.
	frame_ended_o : out interface_port of tlm_analysis of MONITOR 
	xserial_frame_s is instance;
	keep bind (frame_ended_o, empty);
      
      
	-- Passing events to upper components
	frame_started_eo : out event_port is instance;
	keep bind (frame_started_eo, empty);
	on frame_started { emit frame_started_eo$;};
	
	unqualified_clock_rise_iep : in event_port is instance;
	keep bind(unqualified_clock_rise_iep, external);
	keep unqualified_clock_rise_iep.hdl_path() == "unqualified_clock_rise";

	-- This field indicates whether the monitor is monitoring the TX or RX
	-- direction.
	direction : xserial_direction_t;


	-- This field holds the logical name of the UVC instance this monitor
	-- is contained in
	agent_name : xserial_env_name_t;
    
    
	inter_frame_delay : uint;
    
	-- This field controls whether the monitor should collect 
	-- coverage information
	has_coverage : bool;

	cur_frame : xserial_simple_frame;

	// Configure the messages going to a file
	log_filename : string;
	run() is also {
            message_manager.set_file_messages(log_filename, me, 
                                              XSERIAL_FILE, MEDIUM);
            message_manager.set_message_format(me, XSERIAL_FILE,
                                               {log_filename}, none, TRUE);
	};

	-- If this field is TRUE then the agent does protocol checking
	has_protocol_checker : bool;

    
	-- This field is a pointer to the monitor for the reverse link 
	-- direction. If such a monitor does not exist (perhaps one link 
	-- direction has been disabled), then this field will be NULL.
	!reverse_monitor : xserial_monitor_u;
    
	-- This field indicates whether the device sending the frames that this
	-- monitor is monitoring is currently ready to receive frames or not.
	!ready : bool;
     
	-- The monitored frame is built up in this field.
	!monitor_frame : MONITOR xserial_frame_s;
    
	-- This field counts the number of frames this monitor detects over the
	-- duration of the test.
	num_frames : uint;
	keep num_frames == 0;
    
	event unqualified_clock_rise is cycle @unqualified_clock_rise_iep$;
	
}; //unit xserial_monitor_u


extend  xserial_simple_frame {
    convert_to_monitor_frame() : MONITOR xserial_frame_s is {
        var new_payload:xserial_frame_payload_s; 
        unpack(packing.high,payload,new_payload);
        result = new with {
            .start_bit = start_bit;
            .payload = new_payload;
            .parity = parity;
            .stop_bit = stop_bit;            
        };
    };
};

'>



