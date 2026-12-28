// ----------------------------------------------------------------------------
// File name   :  simple_ooo_dut_operation.e
// 
// Title       :  simple_ooo_dut_operation.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  Imitating a DUT receiving and transmitting packets.
//                Packets are transmitted by the DUT in random order.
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
    !all_output: list of packet;    
  
    imitate_dut_rx() @sys.any is  {
        var p: packet;
        for i from 0 to TEST_LENGTH do {
            gen p keeping {it.data1 == i};
            monitor_packet_in.packet_ended$.write(p);
            message(LOW, p, " with data ", p.data1, " added to scoreboard");
            wait [1];
            var p_after_block1: packet = p.copy();
            all_output.add(p_after_block1);
        };   
    };
    
    imitate_dut_tx() @sys.any is  {
        wait true(all_output.size() >  2) @sys.any;
        while all_output is not empty {
            var i: uint;
            gen i keeping {
                it >= 0;
                it < all_output.size();
            };
            wait [1];
            monitor_packet_out.packet_ended$.write(all_output[i]);
            message(LOW, all_output[i], " with data ", all_output[i].data1, 
                    ", matched in scoreboard");
            if i != all_output.size() - 1 {
                all_output[i] = all_output.pop();
            } else {
                compute(all_output.pop());
            };
        };
        
        
        wait[10];
        stop_run();
    };
  
    operation() @sys.any is  {
        start imitate_dut_rx();
        start imitate_dut_tx();
    };
    
       

    run() is also {
        start operation();
    };
    
};
'>
