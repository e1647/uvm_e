ex_env1.e 
  
   Used in the UVM Flow example. 

    "very simplified module UVC".

  Defines 
      flow hub, handling burst.  
      flow hub, handling frame and packet.  
      flow checker, handling frame.
  
 
  Environment hierarchy:
  
     env2
         frame_monitor  
         hub    
         checker   
          
      The hub is connected to the monitor and to the checker
  
  
  
                           --------------
                           |             |
    frame_monitor ---------|  env2_hub   |-------checker
                           |             |
                           |____________ |
          

<'
import uvm_flow/e/uvm_flow_top;
import ex_buses;
'>


// define the flow hub and checker
<'
// new hub, for the burst
uvm_create_flow_hub burst_hub using flow_data = burst;

uvm_create_flow_hub env2_hub using flow_data = frame, packet;
uvm_create_flow_checker frame_checker using flow_data = frame;
'>




// instantiate, and connect 

<'

unit env2 {
    frame_monitor  : frame_monitor is instance;
    
    hub            : env2_hub is instance;
  
    checker        : frame_checker is instance;
    
    connect_ports() is also {
        
        // connect the producers - the monitors ports
        hub.connect_producer_monitor(frame_monitor);

        // connect the checker to the hub
        
        hub.connect_consumer_checker(checker);
        hub.frame_hub.connect_consumer(checker.frame_ended_ip);       
    };

    post_generate() is also {
        message_manager.set_message_style (DARK_PURPLE, FRAME_CHECKER);
    };
};
'>