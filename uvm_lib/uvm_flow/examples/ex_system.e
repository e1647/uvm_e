ex_system.e 
  
   Used in the UVM Flow example. 

  "very simplified system UVC".

  
  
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
                           |             |--------|             |
                           |             |        |____________ |       
    frame_monitor ---------|  env2_hub   |
                           |             |-------checker
                           |____________ |
          

  
  
  
  Defines 
     flow hub, hanlding the items handled by env1_hub (ex_env1.e) and env2_hub (ex_env2.e)
     scoreboard, handling trans, frame
     checker, handling packet
  
  Reuses
      env1 and env2, with their hubs and checkers
  
    Environment hierarchy:
 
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

     The system hub is connected to the modules hubs, and to the the system scbd and checker
     
   
          
  
  
<'
import ex_env1;
import ex_env2;

import uvm_scbd/e/uvm_scbd_top;

// define the system hub

uvm_create_flow_hub system_hub using sub_hubs = env1_hub, env2_hub;




extend message_tag : [SYS_SCBD];


unit trans_frame_scbd like uvm_scoreboard {
    scbd_port add_p   : add trans;
    scbd_port match_p : match frame;

    add_p_predict(originator: trans) is only {
        message(SYS_SCBD, LOW, "Adding trans");
    };

    match_p_reconstruct(originator: frame) is only {
        message(SYS_SCBD, LOW, "Matching frame");
    };

    short_name_style(): vt_style is {
        result = DARK_GREEN;
    }; 
};

extend message_tag : [SYS_CHECKER];

unit checker {
    packet_ended_ip :  interface_imp of tlm_analysis of packet using prefix=packet_  is instance;
    power_down_ep    : in event_port is instance;
  
    event power_down is @power_down_ep$;
    
    packet_write(packet : packet) is {
        message(SYS_CHECKER, LOW, "SYS Checker got packet");
    };
    
    on power_down {
        // In real checkers, we would now reset the checker data base etc....
        ///....
    };
};

unit ex_sys {
    m1_env     : env1 is instance;
    m2_env     : env2 is instance;
    scbd       : trans_frame_scbd is instance;
    checker    : checker is instance;
    system_hub : system_hub is instance;
    
    connect_ports() is also {    
        system_hub.connect_producer_hub(m2_env.hub);
        // events coming from m1 hub
        system_hub.connect_producer_hub(m1_env.hub, TRUE);
        
        system_hub.connect_consumer_checker(checker, TRUE);
        system_hub.connect_consumer_checker(scbd);
    };
    
    post_generate() is also {
        message_manager.set_message_style (DARK_GREEN, SYS_CHECKER);
    };
};



'>
