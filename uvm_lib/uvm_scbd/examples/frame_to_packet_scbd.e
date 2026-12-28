// ----------------------------------------------------------------------------
// File name   :  frame_to_packet_scbd.e
// 
// Title       :  frame_to_packet_scbd.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Defining a frame to packet scoreboard.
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
import uvm_scbd/e/uvm_scbd_top.e;


//  Scoreboard definition 
unit simple_scoreboard_u like uvm_scoreboard {
    scbd_port frame_add_p   : add frame;        
    scbd_port packet_match_p: match packet;
    
    
    // frame_add_p_predict()
    //
    frame_add_p_predict(item: frame) is only {
        // Perform same data transformation the DUT performs - add the crc
        var p: packet;
        p = new;
        p.data = item.data;
        p.crc = pack(NULL,p.data).crc_32(0,4);
        add_to_scbd(p);
    };
    
    // packet_match_p_reconstruct()
    //
    packet_match_p_reconstruct(item: packet) is only {
        // remove random part of packet 
        var p: packet;
        p = item.copy(); // preventing reconstruction changes reflect in 
        p.preamble = item.preamble.copy(); // the original item
        p.preamble.clear();
        match_in_scbd(p);
        
    };
};

'>
