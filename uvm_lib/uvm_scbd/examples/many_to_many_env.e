// ----------------------------------------------------------------------------
// File name   :  many_to_many_env.e
// 
// Title       :  many_to_many_env.e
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
import uvm_e/e/uvm_base_class.e;

// data item declaration for this test

struct packet {
    %data1: uint;
    %data2: uint;    
};

struct cell {
    %data: uint;
    !adj_cell:cell;
};


// DUT operation (modeled in e)

unit monitor_a_u like uvm_monitor {
    packet_ended: out interface_port of tlm_analysis of packet is instance;
};
unit monitor_b_u like uvm_monitor {
    cell_ended: out interface_port of tlm_analysis of cell is instance;
};

extend sys {
    env_a: env_a_u is instance;
};

unit env_a_u {
    monitor_packet_in: monitor_a_u is instance;
    monitor_cell_in: monitor_b_u is instance;
    monitor_packet_out: monitor_a_u is instance;
    monitor_cell_out: monitor_b_u is instance;
};


'>
