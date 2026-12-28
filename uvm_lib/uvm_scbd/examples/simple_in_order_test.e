// ----------------------------------------------------------------------------
// File name   :  simple_in_order_test.e
// 
// Title       :  simple_in_order_test.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Test example, running on the simple point to point 
//                environment. 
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
import simple_env.e;
import simple_scbd;
import simple_in_order_dut_operation;


extend env_u {
    
    // Instantiate a simple point to point scoreboard
    scoreboard: simple_scoreboard_u is instance;

    // Connect the scoreboard to the monitor ports
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(scoreboard.packet_add_p);
        monitor_packet_out.packet_ended.connect(scoreboard.packet_match_p);
    };

    // Test definition : send 7 packets
    keep num_of_packets == 7;
};
'>
