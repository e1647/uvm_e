// ----------------------------------------------------------------------------
// File name   :  vr_ad_reset_match_port.e 
// 
// Title       :  upon reset, drop items directed to match port 1
// 
// Project     :  uvm scbd
// 
// Developers  :  
// 
// Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2008-2009 Cadence Design Systems, Inc.
//   All Rights Reserved Worldwide
//
//   Licensed under the Apache License, Version 2.0 (the
//   "License"); you may not use this file except in
//   compliance with the License.  You may obtain a copy of
//   the License at
//
//       http://www.apache.org/licenses/LICENSE-2.0
//
//   Unless required by applicable law or agreed to in
//   writing, software distributed under the License is
//   distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR
//   CONDITIONS OF ANY KIND, either express or implied.  See
//   the License for the specific language governing
//   permissions and limitations under the License.
//----------------------------------------------------------------------
<'
import uvm_scbd/e/uvm_scbd_top.e;

struct packet {
    %data : uint (bits : 32);
};

unit many_to_many_scbd_u like uvm_scoreboard {
    
    scbd_port packet_add_p     : add packet;
    scbd_port packet_match_1_p : match packet;
    scbd_port packet_match_0_p : match packet;

    
    // even packets to port 0, odd - to port 1
    packet_add_p_predict(originator: packet) is only {
        add_to_scbd(originator);

        if originator.data % 2 == 0 then {
            set_match_port(originator, packet_match_0_p);
        } else {
            set_match_port(originator, packet_match_1_p);
        };
    };
    
    
    // upon reset - items sent to match port 2 should be dropped
    reset_scbd() is also {
        for each in all_items {
            if get_match_port(it.originator) == packet_match_1_p {
                it.scbd_status = DROPPED;
            };
        };
    };
};


unit env_u {
    // Instantiate a simple point to point scoreboard
    scoreboard: many_to_many_scbd_u is instance;

    
    monitor_packet_in    : monitor_packet_u is instance;
    monitor_packet_0_out : monitor_packet_u is instance;
    monitor_packet_1_out : monitor_packet_u is instance;


    // Connect the scoreboard to the monitor ports
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(scoreboard.packet_add_p);
        monitor_packet_0_out.packet_ended.connect(scoreboard.packet_match_0_p);
        monitor_packet_1_out.packet_ended.connect(scoreboard.packet_match_1_p);
    };
    
    
    run() is also {
        start operation();
    };
    

   operation() @sys.any is {
        var ps : list of packet;
        gen ps keeping {.size() == 10};
        
       
        for i from 0 to 6 {
            ps[i].data = i;
            monitor_packet_in.packet_ended$.write(ps[i]);
            wait[10];
        };
       
       scoreboard.reset_scbd();
       
       // after reset, assume all packets to match 1 were dropped
       // (this is expected dut behaviour upon reset)
       for i from 0 to 3 {
           monitor_packet_0_out.packet_ended$.write(ps[i*2]);
           wait[10];
       };
        
       
       wait [100] * cycle;
       stop_run();
   };
};


unit monitor_packet_u  {
    packet_ended: out interface_port of tlm_analysis of packet is instance;
};


extend sys {
    env: env_u is instance;
};



'>
