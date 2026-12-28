/*------------------------------------------------------------------------- 
File name   : xserial_monitor.e
Title       : XSerial monitor unit
Project     : XSerial UVC
Created     : 2008
Description : This file contains the private sections of the monitor.
Notes       : The collector collects all activity on the bus and collects
            : information on each frame that occurs.
            : It passes the collected info, after basic processing, to the
            : monitor.
            : The monitor performs higher level process, coverage and checks 
--------------------------------------------------------------------------- 
Copyright (c) 2008 - 2010 Cadence Design Systems,Inc.
  All rights reserved worldwide
-------------------------------------------------------------------------*/ 

<'

package cdn_xserial;

 	
extend xserial_monitor_u {

    tf_testflow_unit;
    keep soft tf_domain == XSERIAL_TF;

    //event tf_phase_clock is only @rx_unqualified_clock_rise;
    event tf_phase_clock is only @sys.any;         
			
    private write_log_header() is {
        -- Write date and time, filename etc. along with field headings to
        -- log file.
        message(XSERIAL_FILE, LOW, 
		append(log_filename, ".elog - created ", date_time()));
        message(XSERIAL_FILE, LOW, "");
        message(XSERIAL_FILE, LOW, 
		"    TIME    DELAY   ENV         DIR DEST   ",
		"PAYLOAD        STATUS");
        message(XSERIAL_FILE, LOW,
		"    ****    *****   ***         *** ****   ",
		"*******        ******");
        message(XSERIAL_FILE, LOW, "");
    }; -- write_log_header()
    
	
    -- This field is used to ensure that the log file header is not
    -- rewritten if reset is reapplied during the test.
    private log_header_written : bool;
    keep log_header_written == FALSE;
    

    -- If this is the beginning of the test, write a file log header. The
    -- log_header_written field is used to prevent the log header being
    -- written again if rerun() is called.
    
    tf_env_setup()@tf_phase_clock is also {
        write_log_header();
    };
    
    
    tf_main_test() @tf_phase_clock is also {  
        
        -- Start the main monitor.
        start collect_frames();
        // Register the thread as running until POST_TEST, non blocking
        tf_get_domain_mgr().register_thread_by_name(me, "collect_frames", 
                                                    POST_TEST, FALSE);
        -- Spec says that we should always come out of reset assuming that
        -- remote device is ready to receive data.
        ready = TRUE; 
        set_ready_if$(1);
    };
    
    private collect_frames() @tf_phase_clock is {
        message(LOW, direction, " collect_frames started");
        while TRUE {
            // Collect a frame:
            collect_a_frame();
        };
    };
    
    
    // Implement the started and ended ports
    //
    
    started_write(frame :  MONITOR xserial_frame_s) is { 
        msg_started(MEDIUM, append(direction, " Monitoring frame"), 
                    monitor_frame);
    };

    ended_write(frame :  MONITOR xserial_frame_s) is {	
        -- Analysis the frame, and udpate its fields accordingly
        frame.name = agent.name;

        if frame.payload is a HALT MESSAGE xserial_frame_payload_s {
            ready = FALSE;
            start set_ready_if$(0);
        };
        
        if frame.payload is a RESUME MESSAGE xserial_frame_payload_s {
            ready = TRUE;
            start set_ready_if$(1);
        };
        
        num_frames += 1;
        message(XSERIAL_FILE, MEDIUM,
		monitor_frame.log_frame(direction));
		message(HIGH, direction, " Monitor detected frame end: ", 
                        monitor_frame);
        
        msg_ended(MEDIUM, append(direction, " Monitoring frame"), 
                  monitor_frame);
        
        if direction == TX {
            agent.tx_frame = monitor_frame;
            emit agent.tx_frame_done;
            
        } else {
            agent.rx_frame = monitor_frame;
            emit agent.rx_frame_done;
        };
    }; // ended_write()
    
    -- This method returns a string that indicates context. It is used
    -- during error reporting.
    package error_header() : string is {
        result = append(direction, " Monitor");
    }; -- err_header()
    
    -- This method reports the current status of the monitor.    
    show_status() is {
        message(LOW, direction, " Monitor detected ", dec(num_frames), 
		" frames");
    }; -- show_status()
    

    
    // Calculate recoreded attributes 
    tr_get_attribute_value(inst: any_struct, name: string): string is also {
        if inst is a xserial_frame_s (f) then {
            result = f.get_attribute_value(name);
        };
    };
    
    private collect_a_frame() @tf_phase_clock is {
        var lob:list of bit;
        monitor_frame = new  MONITOR xserial_frame_s;
        wait_frame_start_if$(inter_frame_delay);
        sync @frame_started;
        
        do_frame_if$(cur_frame);
        //Separated events for TX and RX since could be Simultaneously
        sync @frame_ended;	
        message(HIGH,direction," MONITOR:cur_frame.payload=",cur_frame.payload);
        monitor_frame = cur_frame.convert_to_monitor_frame();
        monitor_frame.inter_frame_delay = inter_frame_delay;
        unpack(packing.low,cur_frame,lob);
        message(HIGH,direction," MONITOR: received the current payload:"); 
        
        monitor_frame.unpack_frame(lob, has_protocol_checker);
        message(MEDIUM, direction, " Monitor detected frame end");
        msg_ended(HIGH, append(direction, " Collecting frame"), 
                  monitor_frame);
        
        emit cover_ended_frame;
        ended_write(monitor_frame);
        frame_ended_o$.write(monitor_frame);
        ;
    };	
	
}; -- extend xserial_monitor_u 

'>


