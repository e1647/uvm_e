ex_env1.e 
  
   Used in the UVM Flow example. 

  "very simplified module UVC".
  
  
  
  Defines 
      flow hub, handling trans and packet.  
      flow checker, handling trans and packet.
  
  
  Environment hierarchy:
  
   env1

         packet_monitor 
         trans_monitor 
         reset_monitor 
         power_monitor 
         hub    
         checker       

    The hub is connected to all the monitors, and to the checker
  
  
                           --------------
    packet_monitor --------|             |
                           |             |
    trans_monitor ---------|             |
                           |  env1_hub   |-------checker
    reset_monitor ---------|             |
                           |             |
    power_monitor ---------|____________ |
          
  
<'
import uvm_flow/e/uvm_flow_top;
import ex_buses;
'>


// define the flow hub
<'
uvm_create_flow_hub env1_hub using flow_data = trans, packet;
'>


// define the flow checker
<'
uvm_create_flow_checker packet_trans_checker using flow_data = trans, packet;

extend packet_trans_checker_flow_kind : [INCREASE, DECREASE];

extend packet_trans_checker {
    // Define the flow
    //    when it starts
    //    when it ends
    //    its kinds
    
    on trans_ended {
        if cur_trans.address < 100 {
            emit flow_started;
        };
    };


    on packet_ended {
        if cur_packet.eof == 1 {
            if cur_packet.data > cur_trans.data {
                update_cur_kind ( INCREASE);
            } else {
                update_cur_kind ( DECREASE);                
            };
            
            emit flow_ended;
        };
    };
    
    
    on flow_ended {
        collect_cover_now();
    };
    
    // Define the checks
    on packet_ended {
        ///if... check that...
    };

    finalize() is also {
        out("==== print info of m1_env.checker");
        print_full_info();
    };

};

'>




// instantiate, and connect 

<'

unit env1 {
    packet_monitor : packet_monitor is instance;
    trans_monitor  : trans_monitor is instance;
    
    reset_monitor : reset_monitor is instance;
    power_monitor : power_monitor is instance;
    
    hub            : env1_hub is instance;
  
    checker        : packet_trans_checker is instance;
        
    connect_ports() is also {
        // data item monitors
        hub.connect_producer_monitor(trans_monitor);
        hub.connect_producer_monitor(packet_monitor);
                
        // system events monitors
        hub.connect_producer_monitor(reset_monitor, TRUE);
        hub.connect_producer_monitor(power_monitor, TRUE);


        // connect the checker to the hub
        // TRUE meaning - connect also the events, so the checker will get its events from this hub
        hub.connect_consumer_checker(checker, TRUE);       
    };

    post_generate() is also {
        message_manager.set_message_style (DARK_PURPLE, PACKET_TRANS_CHECKER);
        specman("echo events *checker*.*clock* off");
    };
};
'>



dummy behaviour, just to fill the coverage, for the demo

<'
extend packet_trans_checker {
   on trans_ended {
        if cur_trans.address < 100 {
            start dummy();
        };
    };
    
    dummy() @sys.any is {
        var g : uint (bits : 3);
        gen g;
        if g >= 6 {
            wait [4] * cycle;
            emit flow_aborted;
        };
    };
    
};

'>