~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_sets.e

Title       : Registers + AHB eVC, sets usage example.

Description : 
   
   This example demonstrates constraining AHB sequences to access only 
   SLAVE 0 addresses without interfering one another. The test runs
   concurrent WR sequences and checks that the Read data is correct.

Notes       :
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2012 Cadence Design Systems, Inc.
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
import vr_ad/e/vr_ad_top;
import vr_ahb/examples/slave_dut/vr_ahb_slave_dut_config;

// Adding slave 0 address space set to the address map.
extend vr_ad_map_kind : [VR_AHB];
extend VR_AHB vr_ad_map {
   s0_dut_set : vr_ad_set;
   connect_pointers() is also {
      // Slave 0 address space is:  0x0..0x1400.
      add_segment(s0_dut_set,0x0,0x1400);
   };
};

// Adding the address map to the ahb environment 
extend vr_ahb_env {
   addr_map : VR_AHB vr_ad_map;
};

// Main sequence runs two concurrent WR sequences
extend MAIN M1 vr_ahb_master_seq {
   !wr_seq: WR vr_ahb_master_seq;
   ad_map : VR_AHB vr_ad_map;
       keep ad_map == driver.get_enclosing_unit(vr_ahb_env).addr_map;
   body() @driver.clock is only {
      driver.raise_objection(TEST_DONE);
      all of {
         {
            // Allocate address space for the sequence
            var wr_area : vr_ad_set = 
            ad_map.alloc_from_set(ad_map.s0_dut_set,0x100,0x1000,16,16,16);
            do wr_seq keeping {
               .address == wr_area.get_address();
               .data.size() == 16;
            };
            // Deallocate the set to enable reuse of the address
            ad_map.dealloc_to_set(ad_map.s0_dut_set,wr_area);
         }; 
         {
            // Allocate address space for the sequence
            var wr_area : vr_ad_set = 
            ad_map.alloc_from_set(ad_map.s0_dut_set,0x100,0x1000,16,16,16);
            do wr_seq keeping {
               .address == wr_area.get_address();
               .data.size() == 16;
            };
            // Deallocate the set to enable reuse of the address
            ad_map.dealloc_to_set(ad_map.s0_dut_set,wr_area);
         }; 
      };
      driver.drop_objection(TEST_DONE);
   }; 
};

// Checking Read after Write
extend vr_ahb_master_seq_kind:[WR];
extend WR vr_ahb_master_seq {
   address: vr_ahb_address;
   data   : list of byte;
    body() @driver.clock is only {
       
       do burst keeping {
          .kind == INCR16;
          .first_address == address;
          .direction == WRITE;
          .size == BYTE;
          .data == data.as_a(list of vr_ahb_data);
       }; 
       
       do burst keeping {
          .kind == INCR16;
          .first_address == address;
          .direction == READ;
          .size == BYTE;
       };
       // Wait to the data
       sync true(burst.transaction_finished == TRUE);
       check that burst.data == data.as_a(list of vr_ahb_data)
         else dut_error("Read data - ",burst.data,
          " is different from the the written data - ",data);
    }; 
 }; 

// Response should be OKAY, to make the example simple
extend MAIN vr_ahb_slave_seq {
   body() @driver.clock is only {
      do response keeping {
         .kind == ONLY_OKAY;
      }; 
   }; 
}; 

// MAIN sequence will handle stop condition, don't use any other mechanism
extend SLAVE_DUT vr_ahb_env {
   keep stop_condition == NONE;
};
'>
