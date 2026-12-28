// ----------------------------------------------------------------------------
// File name   :  error_env.e
// 
// Title       :  error_env.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  error examples for scbd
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
import uvm_e/e/uvm_base_class.e;

unit env_a_u {
    err_sb: err_scbd_u is instance;
    monitor_packet_in1: monitor_a_u is instance;
    monitor_packet_out1: monitor_a_u is instance;
    monitor_packet_out2: monitor_a_u is instance;
   
    // this TCM emulates both DUT and VE behavior. it is done for demonstration purpose only 
    operation() @sys.any is {
        specman("set checks ERROR_CONTINUE");
        var p1: packet;
        var p2: packet;
        var p3: packet;
        // ooo error in order
        // the scoreboard is configured for in order operation. since items match
        // in different order then they were added an error is generated
        gen p1;
        gen p2;
        monitor_packet_in1.monitor_transaction$.write(p1);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        err_sb.all_items.clear();
        err_sb.history.clear();
        // ooo error ooo
        // the scoreboard is configured for ooo of depth 2
        // item 3 is added last and matched first. the depth is 3
        gen p1;
        gen p2;
        gen p3;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_global_ooo_depth(p1,2);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        err_sb.set_item_global_ooo_depth(p2,2);
        wait [1];
        monitor_packet_in1.monitor_transaction$.write(p3);
        err_sb.set_item_global_ooo_depth(p3,2);
        wait [1];
        
        monitor_packet_out1.monitor_transaction$.write(p3);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        err_sb.all_items.clear();
        err_sb.history.clear();
        // port ooo error in order
        // the items are configured for global out of order operation of unlimited depth. 
        // they are configured for match port in order operation. since items match
        // in different order then they were added in the same port an error is generated
        gen p1;
        gen p2;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_global_ooo_depth(p1,UNDEF);
        err_sb.set_item_match_port_ooo_depth(p1,1);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        err_sb.set_item_global_ooo_depth(p2,UNDEF);
        err_sb.set_item_match_port_ooo_depth(p2,1);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        err_sb.all_items.clear();
        err_sb.history.clear();
        // port ooo error ooo
        // the items are configured for global out of order operation of unlimited depth. 
        // they are configured for match port out of order operation of depth 2. since item 3 adds
        // last but matches first, its depth is 3, an error is generated
        gen p1;
        gen p2;
        gen p3;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_global_ooo_depth(p1,UNDEF);
        err_sb.set_item_match_port_ooo_depth(p1,2);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        err_sb.set_item_global_ooo_depth(p2,UNDEF);
        err_sb.set_item_match_port_ooo_depth(p2,2);
        wait [1];
        monitor_packet_in1.monitor_transaction$.write(p3);
        err_sb.set_item_global_ooo_depth(p3,UNDEF);
        err_sb.set_item_match_port_ooo_depth(p3,2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p3);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        // ooo stream error in order
        // the items are configured for global and match port out of order operation of unlimited depth. 
        // they are configured for stream in order operation. since items match
        // in different order then they were added in the same stream an error is generated
        gen p1;
        gen p2;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_global_ooo_depth(p1,UNDEF);
        err_sb.set_item_stream_ooo_depth(p1,1);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        err_sb.set_item_global_ooo_depth(p2,UNDEF);
        err_sb.set_item_stream_ooo_depth(p2,1);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        err_sb.all_items.clear();
        err_sb.history.clear();
        // ooo stream error ooo
        // the items are configured for global and match port out of order operation of unlimited depth. 
        // they are configured for stream out of order operation of depth 2. since item 3 adds
        // last but matches first, its depth is 3, an error is generated
        gen p1;
        gen p2;
        gen p3;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_global_ooo_depth(p1,UNDEF);
        err_sb.set_item_stream_ooo_depth(p1,2);
        wait[1];
        monitor_packet_in1.monitor_transaction$.write(p2);
        err_sb.set_item_global_ooo_depth(p2,UNDEF);
        err_sb.set_item_stream_ooo_depth(p2,2);
        wait [1];
        monitor_packet_in1.monitor_transaction$.write(p3);
        err_sb.set_item_global_ooo_depth(p3,UNDEF);
        err_sb.set_item_stream_ooo_depth(p3,2);
        wait[1];
        monitor_packet_out1.monitor_transaction$.write(p3);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        // wrong port error
        // item matches in a different port then it was set 
        gen p1;
        monitor_packet_in1.monitor_transaction$.write(p1);
        wait[1];
        monitor_packet_out2.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        
        //wrong stream id        
        // item matches in a different port then it was set 
        gen p1;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_stream_id(p1,1);
        wait[1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        
        // MATCH
        // item matches twice (retransmit) 
        gen p1;
        monitor_packet_in1.monitor_transaction$.write(p1);
        wait[1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        
        // DROP
        // item matches after being dropped 
        gen p1;
        monitor_packet_in1.monitor_transaction$.write(p1);
        err_sb.set_item_status(p1,DROPPED);
        wait[1];
        monitor_packet_out1.monitor_transaction$.write(p1);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        //mismatch
        // item matches with bad data
        gen p1;
        gen p2;
        monitor_packet_in1.monitor_transaction$.write(p1);
        wait[1];
        monitor_packet_out1.monitor_transaction$.write(p2);
        wait [1];
        err_sb.all_items.clear();
        err_sb.history.clear();
        //unknown
        // item matches with no add item
        gen p2;
        monitor_packet_out2.monitor_transaction$.write(p2);
        wait [1];
        // scbd not empty and timeout
        err_sb.timeout_value = 5;
        err_sb.enable_timeout = TRUE;
        monitor_packet_in1.monitor_transaction$.write(p1);
        wait [10];
        err_sb.check_timeout();
        wait[100];
        stop_run();
    };
    
    run() is also {
        start operation();
    };

    keep bind (monitor_packet_in1.monitor_transaction,err_sb.packet_add_p);
    keep bind (monitor_packet_out1.monitor_transaction,err_sb.packet_match_p1);
    keep bind (monitor_packet_out2.monitor_transaction,err_sb.packet_match_p2);
    
};

unit monitor_a_u like uvm_monitor {
    monitor_transaction: out interface_port of tlm_analysis of packet is instance;
};

extend sys {
    env_a: env_a_u is instance;
};



'>


