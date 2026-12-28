// ----------------------------------------------------------------------------
// File name   :  many_to_many_ooo_dut.e
// 
// Title       :  many_to_many_ooo_dut.e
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

// this DUT recieves a stream of packets and cells, 
// they emerge on the out port in a random order
#define TEST_LENGTH 12;
extend env_a_u {
    run() is also {
        start operation();
    };
    
    operation() @sys.any is {
        var p: packet;
        var c1: cell;
        var c2: cell;
        var all_output: list of any_struct;    
        for i from 0 to TEST_LENGTH do {
            gen p keeping {
                .data1 == i;
                .data2 == i+TEST_LENGTH+1;
            };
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
                all_output.add(cell1_after_block);
                cell1_after_block.adj_cell = cell2_after_block;
            } else {
                var p_after_block1: packet = p.copy();
                p_after_block1.data1 += 1;
                all_output.add(p_after_block1);
            };
            gen c1 keeping {
                .data == TEST_LENGTH*4 + i;
            };
            monitor_cell_in.cell_ended$.write(c1);
            message(LOW,c1," added to scoreboard");
            wait[1];
            if c1.data%2 == 0 then {
                var packet_after_block: packet;
                gen c2 keeping {
                    .data == TEST_LENGTH *6 + i;
                };
                monitor_cell_in.cell_ended$.write(c2);
                message(LOW,c2," added to scoreboard");

                wait[1];
                packet_after_block = new with {
                    .data1 = c1.data;
                    .data2 = c2.data;
                };
                all_output.add(packet_after_block);
            } else {
                var cell_after_block: cell;
                cell_after_block = c1.copy();
                all_output.add(cell_after_block);
            };
        };
        while all_output is not empty {
            var i: uint;
            gen i keeping {
                it >= 0;
                it < all_output.size();
            };
            if all_output[i] is a cell then {
                var cc: cell;
                cc = all_output[i].as_a(cell);
                monitor_cell_out.cell_ended$.write(cc);
                message(LOW,cc," matched in scoreboard");
                if cc.adj_cell != NULL then {
                    monitor_cell_out.cell_ended$.write(cc.adj_cell);
                    message(LOW,cc.adj_cell," matched in scbd");

                };
            } else {
                var cp: packet;
                cp = all_output[i].as_a(packet);
                monitor_packet_out.packet_ended$.write(cp);
                message(LOW,cp," matched in scoreboard");
            };
            if i != all_output.size() - 1 {
                all_output[i] = all_output.pop();
            } else {
                compute(all_output.pop());
            };
        };             
        wait[10];
        stop_run();
    };
};
'>
