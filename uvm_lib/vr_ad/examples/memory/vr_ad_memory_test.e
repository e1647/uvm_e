~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_memory_test.e

Title       : Basic memory example

Created     : 2004

Description : This example shows how to instantiate a sparse memory and
   how to write a sequence of memory accesses.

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
import vr_ad/examples/vr_ad_cbus_config;

extend ex_c_bus_env {
   mem : vr_ad_mem;  // 1K x 32 bit
       keep mem.size == 1024;
       keep mem.addressing_width_in_bytes == 4;
   connect_pointers() is also {
       addr_map.add_with_offset(0x1000,mem);
   };
};
extend MAIN vr_ad_sequence {
   
   body() @driver.clock is only {      
      var write_data : list of byte;
      var write_addr : vr_ad_addr_t;
      var read_data  : list of byte;
   
      // Memory access using "do mem_op" syntax.
      do mem_op keeping {
         .direction == WRITE;
         .address == 0x1000;
         .data == {1;2;3;4};
      }; 
      
      do mem_op keeping {
         .direction == READ;
         .address == 0x1000;
         .num_of_bytes == 4; 
      };
      
      // Memory accesses using write_mem and read_mem macros.
      // Checking a READ after WRITE.
      for i from 1 to 10 {
         gen write_data keeping {
            .size() == 4;
         };
         
         gen write_addr keeping {
            it >= 0x1000;
            it < 0x1400;
         };
         
         write_mem write_addr write_data;
         read_mem write_addr read_data 4;
         check that read_data == write_data
           else dut_error("Mismatch: ",i," Addr: ",write_addr,
            " Data: ",write_data, " Read: ", read_data);
      };
   };
};

//----------------------------------------------------------------------

extend ex_c_bus_driver {
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is only {
      if op_item.direction == WRITE {
         sequence.write_int(op_item.address, op_item.get_data());
      } else {
            result.add(pack(packing.low,sequence.read_int(op_item.address)));
      };
   };
};

'>
