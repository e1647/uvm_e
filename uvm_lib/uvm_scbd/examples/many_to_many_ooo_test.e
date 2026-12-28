// ----------------------------------------------------------------------------
// File name   :  many_to_many_ooo_test.e
// 
// Title       :  many_to_many_ooo_test.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  examples for scbd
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

import uvm_scbd/examples/many_to_many_env.e;
import many_to_many_ooo_dut.e;
import many_to_many_scbd.e;
    
extend env_a_u {
    // configuring the scoreboard to work in an out of order mode
    keep many_to_many_sb.global_ooo_depth == (TEST_LENGTH+1) * 3;
    // scoreboard instantiation   
    many_to_many_sb: many_to_many_scbd_u is instance;
    // port connectivity
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(many_to_many_sb.packet_add_p);
        monitor_packet_out.packet_ended.connect(many_to_many_sb.packet_match_p);
        monitor_cell_in.cell_ended.connect(many_to_many_sb.cell_add_p);
        monitor_cell_out.cell_ended.connect(many_to_many_sb.cell_match_p);
    };
};

'>