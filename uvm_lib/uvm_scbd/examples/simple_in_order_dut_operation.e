// ----------------------------------------------------------------------------
// File name   :  simple_in_order_dut_operation.e
// 
// Title       :  simple_in_order_dut_operation.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Imitating a packet-to-packet DUT. To be used in some of
//                the examples.
//                Creates packets, and passes to the monitors.
//                Packets are transmitted by the DUT in first in first out 
//                order.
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
    num_of_packets : uint;
      keep soft num_of_packets == TEST_LENGTH;
    
    run() is also {
        start operation();
    };
    
    operation() @sys.any is {
        var p: packet;
        var p_after_block: packet;
        
        for i from 0 to num_of_packets-1 do {
            gen p keeping {it.data1 == i};
            monitor_packet_in.packet_ended$.write(p);
            message(LOW, p, " with data ", p.data1, ", added to scoreboard");
            wait [1];
            p_after_block = p.copy();
            monitor_packet_out.packet_ended$.write(p_after_block);
            message(LOW, p_after_block,  " with data ", p_after_block.data1, 
                    ", matched in scoreboard");
        };
        
        wait[10];
        stop_run();
    };
};
'>
