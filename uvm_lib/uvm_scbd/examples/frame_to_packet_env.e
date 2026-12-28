// ----------------------------------------------------------------------------
// File name   :  frame_to_packet_env.e
// 
// Title       :  frame_to_packet_env.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Sample environment of a DUT 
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

// data items declaration for this test

struct packet {
    %preamble: list of bit;
    %data: uint;
    %crc: uint;    
};
struct frame {
    %data: uint;
};


// Simple VE definitions.
// For simplicity of the example, the env containing only two monitors.
// No other verification components participate in this example (BFMs, ...)

unit monitor_packet_u like uvm_monitor {
    packet_ended: out interface_port of tlm_analysis of packet is instance;
};

unit monitor_frame_u like uvm_monitor {
    frame_ended: out interface_port of tlm_analysis of frame is instance;
};

extend sys {
    env_a: env_u is instance;
};

unit env_u {
    monitor_frame_in  : monitor_frame_u is instance;
    monitor_packet_out: monitor_packet_u is instance;    
};

'>
