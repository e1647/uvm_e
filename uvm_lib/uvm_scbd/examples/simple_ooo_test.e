// ----------------------------------------------------------------------------
// File name   :  simple_ooo_test.e
// 
// Title       :  simple_ooo_test.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Test of the point to point, out of order, scoreboard.
//                Constrain the field scoreboard.global_ooo_depth 
//
//                This configures the scoreboard to allow out of order 
//                operation. Packets are not expected to be transmitted in 
//                same order they were received.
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
import simple_ooo_dut_operation;

extend env_u {
    
    // Instantiation the point to point scoreboard
    scoreboard: simple_scoreboard_u is instance;
    
    // Configuration - The out of order depth can be up to TEST_LENGTH
    keep scoreboard.global_ooo_depth == TEST_LENGTH;
    
    // Connect monitors ports to the scoreboard ports
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(scoreboard.packet_add_p);
        monitor_packet_out.packet_ended.connect(scoreboard.packet_match_p);
    };

};
'>
