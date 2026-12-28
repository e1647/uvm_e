ex_buses.e
  
  
  Used in the UVM Flow example. 
  
  Implementing several dummy monitors that are to be connected to the checkers, via hubs
  

  
<'
define NUM_OF_ITEMS 50;

struct packet {
    %data : byte;
    %eof  : bit;
      keep soft eof == 0;
};

unit packet_monitor {
    
    // this is not going to be connected to anything...
    // just to check that it is not connected by mistake
    packet_ended_ip : in interface_port of tlm_analysis of packet is instance;
    write(p : packet) is {
        out("");
    };
    
    packet_ended_op : out interface_port of tlm_analysis of packet is instance;
    scenario() @sys.any is {       
        while TRUE {
            wait @sys.packet_now;
             packet_ended_op$.write(sys.packet);
        };
    };
    run() is also {
        start scenario();
    };
};

struct trans {
    %address : byte;
    %data    : byte;
};

unit trans_monitor {
    trans_ended_op : out interface_port of tlm_analysis of trans is instance;
    scenario() @sys.any is {
        while TRUE {
            wait @sys.trans_now;
            trans_ended_op$.write(sys.trans);
        };
    };
    run() is also {
        start scenario();
    };
};


struct frame {
    %address : byte;
};

unit frame_monitor {
    frame_ended_op : out interface_port of tlm_analysis of frame is instance;
    scenario() @sys.any is {
         while TRUE {
            wait @sys.frame_now;
            frame_ended_op$.write(sys.frame);
        };
    };
    run() is also {
        start scenario();
    };
};



struct burst {
    %data : byte;
};

unit burst_monitor {
    burst_ended_op : out interface_port of tlm_analysis of burst is instance;
    scenario() @sys.any is {
         while TRUE {
            wait @sys.burst_now;
            burst_ended_op$.write(sys.burst);
        };
       
    };
    run() is also {
        start scenario();
    };
};
'>





note: by naming the event port these names, the bind to the hub can be automatic
<'
unit reset_monitor {
    reset_ep : out event_port is instance;
    keep soft bind (reset_ep, empty);
    
    dummy_scenario() @sys.any is {
        while TRUE {
            wait @sys.reset_now;
            emit reset_ep$;
        };
    };
    
    run() is also {
        start dummy_scenario();
    };
};

unit power_monitor {
    power_down_ep : out event_port is instance;
    keep soft bind(power_down_ep, empty);
    
    dummy_scenario() @sys.any is {
        while TRUE {
            wait @sys.power_now;
            emit power_down_ep$;
        };
    };
    
    run() is also {
        start dummy_scenario();
    };  
};


extend sys {
    packet : packet;
    trans  : trans;
    frame  : frame;
    burst  : burst;
    
    event packet_now;
    event trans_now;
    event frame_now;
    event burst_now;
    event reset_now;
    event power_now;


    // 
    // some "dummy scenario", just to get data passed, for demo purposes
    //
    one_flow(legal : bool) @any is {
        trans.address = 0x30;
        
        
        emit trans_now;
        
        wait [10] * cycle;
        packet.data = 15;
        emit packet_now;
        wait [10] * cycle;
        packet.data = 25;
        packet.eof = 1;
        emit packet_now;
        
        if legal {
            frame.address = 0x30;
        } else {
            frame.address = 0x0;
        };
        emit frame_now;
        
        wait [10] * cycle;
        burst.data = 25;
        emit burst_now;
        wait [10] * cycle;
    };
    
    // 
    // some "dummy scenario", just to get data passed, for demo purposes
    //
    dummy_scenario() @any is {
        raise_objection(TEST_DONE);
        wait [10] * cycle;
        
        // one legal flow
        
        one_flow(TRUE);
        
        
        // one flow interrupted with a reset
        all of {
            {
                start one_flow(TRUE);
            };
            {
                wait [20] * cycle;
                emit reset_now;
            };
        };
        
        // one flow interrupted with a power down
        // comment out, so will have "legal" floe instead
        wait [10] * cycle;

                all of {
            {
                start one_flow(TRUE);
            };
            {
                wait [20] * cycle;
                emit power_now;
            };
        };

        
        wait [20] * cycle;
        // one illegal (unrecosgnized) flow
        one_flow(FALSE);
        
        
        
        wait [20] * cycle;
        drop_objection(TEST_DONE);
    };
    
    
    run() is also {
        start dummy_scenario();
    };

};
'>

