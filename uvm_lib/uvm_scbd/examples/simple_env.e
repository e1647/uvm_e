// ----------------------------------------------------------------------------
// File name   :  simple_env.e
// 
// Title       :  simple_env.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Simple VE of a packet-to-packet DUT.
//                The env unit contains two monitors. One for DUT input,
//                the other to DUT output.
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

// data item declaration for this environment

struct packet {
    %data1: uint;
};



// Simple VE definitions.
// For simplicity of the example, the env containing only two monitors.
// No other verification components participate in this example (BFMs, ...)

unit monitor_packet_u like uvm_monitor {
    packet_ended: out interface_port of tlm_analysis of packet is instance;
};

extend sys {
    env_a: env_u is instance;
};

unit env_u {
    monitor_packet_in  : monitor_packet_u is instance;
    monitor_packet_out : monitor_packet_u is instance;    
};

'>
