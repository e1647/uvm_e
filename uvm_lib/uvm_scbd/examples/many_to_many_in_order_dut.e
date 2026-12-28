ls man// ----------------------------------------------------------------------------
// File name   :  many_to_many_in_order_dut.e
// 
// Title       :  many_to_many_in_order_dut.e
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
import many_to_many_env.e;
extend env_a_u {
    run() is also {
        start operation();
    };
    operation() @sys.any is {
        var p: packet;
        var c1: cell;
        var c2: cell;
        for i from 0 to 6 do {
            gen p;
            monitor_packet_in.packet_ended$.write(p);
            message(LOW,p," added to scoreboard");
            wait [1];
            if p.data1%2 == 0 then {
                var cell1_after_block: cell;
                var cell2_after_block: cell;
                cell1_after_block = new with {
                    .data = p.data1;
                };
                cell2_after_block = new with {
                    .data = p.data2;
                };
                monitor_cell_out.cell_ended$.write(cell1_after_block);
                message(LOW,cell1_after_block," matched in scoreboard");
                wait[1];
                monitor_cell_out.cell_ended$.write(cell2_after_block);
                message(LOW,cell2_after_block," matched in scoreboard");
                wait[1];
            } else {
                var p_after_block1: packet = p.copy();
                p_after_block1.data1 += 1;
                monitor_packet_out.packet_ended$.write(p_after_block1);
                message(LOW,p_after_block1," matched in scoreboard");
            };
            gen c1;
            monitor_cell_in.cell_ended$.write(c1);
            message(LOW,c1," added to scoreboard");
            wait[1];
            if c1.data%2 == 0 then {
                var packet_after_block: packet;
                gen c2;
                monitor_cell_in.cell_ended$.write(c2);
                message(LOW,c2," added to scoreboard");
                wait[1];
                packet_after_block = new with {
                    .data1 = c1.data;
                    .data2 = c2.data;
                };
                monitor_packet_out.packet_ended$.write(packet_after_block);
                message(LOW,packet_after_block," matched in scoreboard");
                wait[1];
            } else {
                var cell_after_block: cell;
                cell_after_block = c1.copy();
                monitor_cell_out.cell_ended$.write(cell_after_block);
                message(LOW,cell_after_block," matched in scoreboard");
                wait[1];
            };
        };
        wait[10];
        stop_run();
    };
};
'>