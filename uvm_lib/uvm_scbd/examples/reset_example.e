// ----------------------------------------------------------------------------
// File name   :  reset_example.e
// 
// Title       :  reset the scbd during simulation
// 
// Project     :  uvm scbd
//    
// Developers  :  
// 
// Created     :  2014
// 
// Description :  A Point to point, data transformation, Scoreboard.
//
//                The environment uses Testflow, and upon rerun_phase - resets 
//                the Scoreboard.  
//           
//                Reset behaviour in this env:
//                      the first item in the items list marked as as DROPPED, 
//                          assuming we are sure it was reset
//                      all other items marked as UNCERTAIN -  not knowing for
//                          sure what happened to them during the reset 
//
//                The implementation of reset_scbd() depending on the DUT, what
//                we expect to happen upon reset.
//
//                Suggestions of implementations could be, for example
//                    - mark all items as DROPPED
//                    - remove items from the scoreboard
//                    - check the items before marking them them
//                    - remove just items belonging to specific stream (have, eg, stream_id == 2)
// 
// Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2015 Cadence Design Systems, Inc.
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
import uvm_e/e/uvm_e_top.e;
import uvm_scbd/e/uvm_scbd_top.e;

struct packet {
    %data: byte;   
};


unit simple_scoreboard_u like uvm_scoreboard {
    scbd_port packet_add_p   : add packet;
    scbd_port packet_match_p : match packet;
    
    on reset_started {
        reset_scbd();
    };

    // implement behaviour upon reset
    // our example behaviour: 
    //      the first item in the items list as as DROPPED 
    //           assuming we are sure it was reset
    //      mark all other items as UNCERTAIN -  not knowing for sure what
    //                                           happened to them during the reset 
    //
    // The implementation of reset_scbd() depending on the DUT, what we expect 
    // to happen upon reset.
    // Suggestions of implementations could be, for example
    //   - mark all items as DROPPED
    //   - remove items from the scoreboard
    //   - check the items before marking them them
    //   - remove just items belonging to specific stream (have, eg, stream_id == 2)
    reset_scbd() is {
        out("\n========= Reseting Scoreboard =========\n");
        // The 1st PENDING item - mark as DROPPED
        var first_pending := all_items.first(.scbd_status == PENDING);
        
        if first_pending != NULL {
            set_scbd_item_status(first_pending, DROPPED);
        };
        
        for each in get_all_scbd_items() {
            if get_scbd_item_status(it) == PENDING {
                set_scbd_item_status(it, UNCERTAIN);
            };
        };
    }; // reset_scbd()
    
    
};
'>


The "UVC" using this scoreboard


<'
extend tf_domain_t : [SAMPLE_ENV];

unit env_u like uvm_env {
    tf_testflow_unit;
    keep tf_domain == SAMPLE_ENV;
    event tf_phase_clock is only @sys.any;
    
    // Instantiate a simple point to point scoreboard
    scoreboard: simple_scoreboard_u is instance;

    
    monitor_packet_in  : monitor_packet_u is instance;
    monitor_packet_out : monitor_packet_u is instance;


    // Connect the scoreboard to the monitor ports
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(scoreboard.packet_add_p);
        monitor_packet_out.packet_ended.connect(scoreboard.packet_match_p);
    };


    
    tf_reset() @tf_phase_clock is also {
        emit scoreboard.reset_started;
        // imitate some reset ...
        wait [35] * cycle;
    };
    
    tf_main_test() @tf_phase_clock is also {
        // only now we can assume the whole reset and initialiation process ended, 
        // and reached stable state
        emit scoreboard.reset_ended;
        if tf_get_domain_mgr().get_invocation_count(MAIN_TEST) < 2 {
            // non reigstered - will run onces, until its end (uneffected by rerun)
            start send_items();
            // tf_get_domain_mgr().register_thread_by_name(me, "send_items", MAIN_TEST, TRUE);
            start rerun_during_test();
        };
        // just do something...
        wait [1000] * cycle;
    };
    
    rerun_during_test() @tf_phase_clock is {
        wait @sys.rerun_now;
        tf_get_domain_mgr().rerun_phase(HARD_RESET);   
    };
    
    
    // Test scenario: 
    // Pass items to ADD port, pass items to MATCH port
    // After some items - there is rerun. 
    // Expect that items that are in the scbd during that time - are marked as UNCERTAIN
    
    send_items() @sys.any is {
        var ps : list of packet;
        gen ps keeping {.size() == 10};
        
        monitor_packet_in.packet_ended$.write(ps[0]);
        wait[10];
        monitor_packet_in.packet_ended$.write(ps[0]);

        // Add two items to the scoreboard
        for i from 1 to 2 {
            wait[10];
            monitor_packet_in.packet_ended$.write(ps[i]);
        };
        
        // imitatiate reset
        emit sys.rerun_now;
        wait[10];
        
        // do not send #1 - assume it was lost in the reset
       
        // send second item to match port
        monitor_packet_out.packet_ended$.write(ps[2]);
           
        for i from 3 to 4 {
            out("add ", i);
            monitor_packet_in.packet_ended$.write(ps[i]);
            wait[10];
        };
        for i from 3 to 4 {
            out("match ", i);
            monitor_packet_out.packet_ended$.write(ps[i]);
            wait[10];
        };
        
 
        wait[10];
        tf_get_domain_mgr().unregister_thread();
    };

    imitate_reset() @sys.any is {
        
    };
};


unit monitor_packet_u  like uvm_monitor {
    packet_ended: out interface_port of tlm_analysis of packet is instance;
};


extend sys {
    env: env_u is instance;
    
    event rerun_now;
    run() is also {
        specman("trace testflow");
        specman("trace scbd");
    };
   
};
'>
