// ----------------------------------------------------------------------------
// File name   :  frame_to_packet_test.e
// 
// Title       :  frame_to_packet_test.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Test of the Point to point, data transformation, Scoreboard.
  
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
import frame_to_packet_env.e;
import frame_to_packet_scbd;
import frame_to_packet_dut_operation;


extend env_u {
    // Instantiate a simple point to point scoreboard
    scoreboard: simple_scoreboard_u is instance;

    // Connect the scoreboard to the monitor ports
    connect_ports() is also {
        monitor_frame_in.frame_ended.connect(scoreboard.frame_add_p);
        monitor_packet_out.packet_ended.connect(scoreboard.packet_match_p);
    };


    // Test definition : send 8 frames
    keep num_of_frames == 8;
};
'>
