// ----------------------------------------------------------------------------
// File name   :  many_to_many_scbd.e
// 
// Title       :  many_to_many_scbd.e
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
import uvm_scbd/e/uvm_scbd_top.e;
import uvm_scbd/examples/many_to_many_env.e;

// DUT operation is reflected in the scoreboard 

unit many_to_many_scbd_u like uvm_scoreboard {
    scbd_port packet_add_p : add packet;    
    scbd_port cell_add_p: add cell;
    
    // packet interface :
    // for each packet
    //     if its first data is even then it should be fragmented into cells 
    //         1. create a cell for each of its data fields
    //         2. add them to the scoreboard
    //     else it should be transfered as a packet
    //         1. change the data according to protocol
    //         2. add it to the scoreboard
    
    packet_add_p_predict(originator: packet) is only {
        // out port prediction
        if originator.data1%2 == 0 then {
            // cell predicted
            var predicted_cells: list of cell;
            predicted_cells.add(new cell with {
                .data = originator.data1;
            });
            predicted_cells.add(new cell with {
                .data = originator.data2;
            });
            for each in predicted_cells {
                //add to scoreboard and set predicted match port
                add_to_scbd(it);
                set_match_port(it,cell_match_p);
            };
        } else {
            // packet predicted
            var predicted_packet: packet;
            predicted_packet = originator.copy();  
            predicted_packet.data1 += 1;
            //add to scoreboard and set predicted match port
            add_to_scbd(predicted_packet);
            set_match_port(predicted_packet,packet_match_p);
        };
    };

    // value holders for status keeping
    !stored_data: uint;
    !stored_originator: cell;
    !in_reassembly: bool;
    
    // cell interface :
    // for each cell:
    //     if the cell interface is in reassembly
    //         create packet from current cell and reassembled cell.
    //         add the created packet to the scoreboard's packet port
    //     else if its  data is even then it should stored for future reassembly 
    //         1. store the cell's data in the stored_data field (specific field. not generic)
    //         2. store the cell itself (for debug/visibility) and set the in_reassebly field
    //         NOTE: these fields are all specific to this scoreboard. it is DUT specific
    //     else it should be transfered as a cell
    //         1. add it to the scoreboard
    
    cell_add_p_predict(originator: cell) is only {
        if in_reassembly {
            var predicted_packet: packet;
            predicted_packet = new with {
                .data1 = stored_data;
                .data2 = originator.data;
                
            };
            add_to_scbd(predicted_packet);
            set_match_port(predicted_packet,packet_match_p);
            in_reassembly = FALSE;
        } else if originator.data%2 == 0 then {
            stored_data = originator.data;
            stored_originator = originator.copy();
            in_reassembly = TRUE;
        } else {
            var predicted_cell: cell;
            predicted_cell = originator.copy();
            add_to_scbd(predicted_cell);
            set_match_port(predicted_cell,cell_match_p);
        };
    };
    
    scbd_port packet_match_p: match packet;
    scbd_port cell_match_p: match cell;
};

'>
