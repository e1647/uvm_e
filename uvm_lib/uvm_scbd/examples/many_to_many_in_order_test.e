// ----------------------------------------------------------------------------
// File name   :  many_to_many_in_order_test.e
// 
// Title       :  many_to_many_in_order_test.e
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
import many_to_many_in_order_dut.e;
import many_to_many_scbd.e;

// only instantiation and connection required 
extend env_a_u {
    many_to_many_sb: many_to_many_scbd_u is instance;
    
    connect_ports() is also {
        monitor_packet_in.packet_ended.connect(many_to_many_sb.packet_add_p);
        monitor_packet_out.packet_ended.connect(many_to_many_sb.packet_match_p);
        monitor_cell_in.cell_ended.connect(many_to_many_sb.cell_add_p);
        monitor_cell_out.cell_ended.connect(many_to_many_sb.cell_match_p);
    };
};

'>