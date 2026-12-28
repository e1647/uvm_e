// ----------------------------------------------------------------------------
// File name   :  error_scbd.e
// 
// Title       :  error_scbd.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  examples for scbd errors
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
import uvm_scbd/e/uvm_scbd_top.e;

struct packet {
    %data1: uint;
    %data2: uint;    
};
// this scoreboard has one add port and two match ports
// it predicts all data items to be forwarded to packet_match_p1
unit err_scbd_u like uvm_scoreboard {
    
    
    scbd_port packet_add_p : add packet;
    
    scbd_port packet_match_p1: match packet;
    scbd_port packet_match_p2: match packet;
    
    
    packet_add_p_predict(originator: packet) is only{
        add_to_scbd(originator);
        set_match_port(originator,packet_match_p1);
    };
};

'>
