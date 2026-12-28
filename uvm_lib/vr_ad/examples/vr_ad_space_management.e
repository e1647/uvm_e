~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_space_management.e

Title       : Address space management example

Description : This example demonstrates address space management using Sets.

Notes       :
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2008-2010 Cadence Design Systems, Inc.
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
import vr_ad_cbus_config;

extend ex_c_bus_env {
   reg_file : XCORE vr_ad_reg_file;      // Instantiate XCORE reg_file
       keep soft reg_file.size == 256;
   post_generate() is also {
      // Add reg-file to the address map
      addr_map.add_with_offset(0x100,reg_file);
   };
};

// MAIN sequence 
extend MAIN vr_ad_sequence {
   !tx_data : VR_AD_TX_DATA vr_ad_reg;
   data : uint(bits:8);
   
   body() @driver.clock is only {      
      var map : EX_CBUS_MAP vr_ad_map = driver.addr_map.as_a(EX_CBUS_MAP vr_ad_map);
      message(LOW,"cacheable_set before allocation: ", map.cacheable_set); 
      // Allocate 50 bytes from the cacheable area. The requested allocation is
      // between addresses [0..0x100] and with alignment 2
      message(LOW,"allocate 50 bytes in cacheable_set: "); 
      var allocated_from_cache := 
        map.alloc_from_set(map.cacheable_set,0x0,0x100,50,50,2);
      if allocated_from_cache != NULL {
         message(LOW,"allocated cached addresses: ", allocated_from_cache);
         message(LOW,"cacheable_set after allocation: ", map.cacheable_set); 
         // Check if an address is in the set using is_in_set():
         message(LOW,"address 50 is ",map.is_in_set(map.cacheable_set,0x50) ? "in set" : "not in set");
      
         // Do some register operations:
         write_reg tx_data {.data == data};
         read_reg tx_data;
      
         // Deallocate the range
         map.dealloc_to_set(map.cacheable_set,allocated_from_cache);
         message(LOW,"cacheable_set after deallocation: ", map.cacheable_set ); 
      };
   };
};

extend EX_CBUS_MAP vr_ad_map {
   cacheable_set : vr_ad_set;    // Cacheable regions set
   post_generate() is also {
      // Initialize the set of cacheable regions
      add_segment(cacheable_set,0x0,0x150);
      add_segment(cacheable_set,0x300,0x400);
   };
};

extend sys {
    run() is also {
        specman("trace vr_ad on");
    };
};
   
'>
