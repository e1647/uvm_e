/*-------------------------------------------------------------------------  
File name   : ex_freshness_in_seqs.e 
Title       : Freshness in Sequences example
Project     : UVM-e 
Created     : 2009
Description : This file demonstrates using the sequences API introduced in 
            : IES8.2
            : Sending items to the driver using the deliver_item instead
            : of the do action, makes it much easier to perform fresh 
            : generation (generate right before sending), without the need 
            : to use pre_do() or mid_do(). 
            : The item is generated only after the sequence got grant from 
            : the driver. The grant means that the item will be sent 
            : immediately to the bfm, will not wait in the driver queue.
Notes       : 
--------------------------------------------------------------------------- 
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
-------------------------------------------------------------------------*/ 

<'
import uvm_e/e/uvm_e_top.e;
import ex_seq_def;
'>

<'
extend packet_sequence_kind : [FRESH_GEN];

extend FRESH_GEN packet_sequence {
    !packet : packet;
    body()@driver.clock is {
        driver.raise_objection(TEST_DONE);
        
        for i from 0 to 9 { 
            driver.wait_for_grant(me);
            gen packet keeping {
                // constrain the size based on current status 
                // of the DUT's fifo
                it.size == driver.get_fifo_size();
            };
            driver.deliver_item(packet);
        };
        
        driver.drop_objection(TEST_DONE);
    };
};

extend MAIN packet_sequence {
    keep sequence.kind == FRESH_GEN;
    keep count == 1;
};
'>



