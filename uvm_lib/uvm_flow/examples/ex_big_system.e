ex_big_system.e 
  
   Used in the UVM Flow example. 

  "very simplified system UVC, containins a sub system".

  
  
  
  
                            --------------
    packet_monitor --------|             |
                           |             |-------checker
    trans_monitor ---------|             |
                           |  env1_hub   |-------- --------------
    reset_monitor ---------|             |--------|             |
                           |             |--------|             |      
    power_monitor ---------|____________ |--------| system_hub  |-------fhecker
                                                  |             |
                           --------------         |             |-------scbd
                           |             |--------|             |        -------------------
                           |             |        |             |--------|                 |     
    frame_monitor ---------|  env2_hub   |        |             |--------|                 |
                           |             |        |             |--------|                 |
                           |             |        |             |--------|                 |
                           |             |        |_____________|--------|                 |
                           |             |                               |                 |
                           |             |-------checker                 |                 |
                           |____________ |                               |                 |
                                                                         |                 |
                           --------------                                |                 |
                           |            |                                | big_system_hub  | 
    burst_monitor----------| burst_hub  |--------------------------------|                 |     
                           |            |                                |                 |
                           --------------                                -------------------
  
  
  
  Defines:
      Hub, handling same items that are handled by the burst hub and the 
      system hub (burst, trans, packet, frame)
      
    flow_checker, handling trans, packet, frame, burst
  
  
  
  Reuses:
      ex_sys, with its subcomponents env1 and env2, and checkers and hubs
  
  Environment hierarchy:

  
  ex_big_system  
      ex_sys    
         m1_env      
            packet_monitor 
            trans_monitor 
            reset_monitor 
            power_monitor 
            hub    
            checker       
         m2_env 
            frame_monitor  
            hub    
            checker           
        scbd     
        checker   
        system_hub  
      burst_monitor   
      burst_hub      
      big_system_checker  
      big_system_hub         
  
  
  
<'
import ex_system;


// system hub
uvm_create_flow_hub big_system_hub using sub_hubs = burst_hub, system_hub;


uvm_create_flow_checker big_system_checker using flow_data = trans, packet, frame, burst;


extend big_system_checker_flow_kind : [SIMPLE, MULTI_FRAMES];

extend big_system_checker {
    cur_flow_address : byte;
    !frames_counter  : uint;
    
    on flow_started {
        frames_counter = 0;;
    };
    
    trans_write(trans : trans) is also {        
        cur_flow_address = trans.address;
        update_cur_kind( SIMPLE);
        emit flow_started;
    };
    
    frame_write(frame : frame) is also {
        if cur_flow_address != frame.address {
            // not expected address
            emit flow_aborted;
        };
        frames_counter += 1;
        if frames_counter > 1 {
            update_cur_kind ( MULTI_FRAMES);
        };
    };
    
    
    update_cur_kind (val : big_system_checker_flow_kind ) is also {
       
    };
    
    
    burst_write(burst : burst) is also {
        emit flow_ended;
    };
    
    on flow_ended {
        collect_cover_now();
    };


    short_name_style(): vt_style is {
        result = WHITE;
    }; 
    post_generate() is also {
        message_manager.set_screen_messages(me, BIG_SYSTEM_CHECKER, HIGH);
        specman("echo events big_system_checker.*ed");
        specman("echo events *checker*.flow_*");
    };
};


unit ex_big_system {
    ex_sys        : ex_sys is instance;
    
    burst_monitor : burst_monitor is instance;
    burst_hub     : burst_hub is instance;
    
    big_system_checker : big_system_checker is instance;
    big_system_hub     : big_system_hub is instance;
    
    connect_ports() is also {  
      
        burst_hub.connect_producer_monitor(burst_monitor);
        // producers to the big system hub
        
        // some items it gets from the system_hub, including the events
        big_system_hub.connect_producer_hub(ex_sys.system_hub, TRUE);
       
        // the burst it gets from the burst monitor
        big_system_hub.connect_producer_monitor(burst_monitor);
        
        // consumer check
        // this will connect the 4 data ports, + event ports
        big_system_hub.connect_consumer_checker(big_system_checker, TRUE);
    };

   
    
    finalize() is also {
        out("==== print info of big_system_checker");
        big_system_checker.print_full_info();
    };  
    
};


'>

