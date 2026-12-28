// ----------------------------------------------------------------------------
// File name   :  frame_to_packet_dut_operation.e
// 
// Title       :  frame_to_packet_dut_operation.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Imitiating DUT behaviour.
//                Receives a frame, based on the frame creates a packet, 
//                and sends the packet.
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

#define TEST_LENGTH 12;

extend env_u {
    num_of_frames: uint;
      keep soft num_of_frames == TEST_LENGTH;
    
    operation() @sys.any is {
        var p: packet;
        var f: frame;
        var preamble_len: uint;
        
        for i from 0 to num_of_frames-1 do {
            gen f keeping {it.data == i};
            monitor_frame_in.frame_ended$.write(f);
            message(LOW, f, " with data ", f.data, ",  added to scoreboard");
            wait [1];
            p = new;
            p.data = f.data;
            // crc is computed from data - can be predicted
            p.crc = pack(NULL,p.data).crc_32(0,4);
            gen preamble_len keeping {
                it > 0;
                it < 15;
            };
            // preamble is random and added to packet after frame was 
            // monitored 
            for i from 0 to preamble_len - 1 do {
                p.preamble.add(i%2);
            };
            monitor_packet_out.packet_ended$.write(p);
            message(LOW, p, " with data ", p.data, ",  matched in scoreboard");
        };
        
        wait[10];
        stop_run();
    };

    run() is also {
        start operation();
    };

};
'>
