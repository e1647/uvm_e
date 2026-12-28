~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_simple_desc.e

Title       : Example of basic descriptors

Created     : 2004

Description : This example shows how to generate a descriptor, allocate an 
              address space for it, and write its content, on the bus, to 
              the memory.
              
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

// Declare a new descriptor type.
mem_obj_def EX_DESC {
   mem_fld kind  : [A,B](bits:1) : cov;
   mem_fld data1 : uint(bits:31);
   mem_fld data2 : uint(bits:32);
};

// Add the memory to the address map.
extend ex_c_bus_env {
   mem : vr_ad_mem;
       keep mem.size == 1000;
   
   connect_pointers() is also {
      addr_map.add_with_offset(0x100,mem);
   };
};

extend MAIN vr_ad_sequence {
   !cur_desc  : EX_DESC vr_ad_mem_obj;
   
   body() @driver.clock is only {
      // Get a reference to the memory
      var mem : vr_ad_mem = driver.addr_map.get_mem_by_address(0x100);
      var desc_addr : vr_ad_addr_t;
  
      for i from 1 to 10 {
         gen cur_desc;
        
         // Allocate a random address space for the descriptor.
         // Allocate from address range [0..200] with alignment of 4.
         desc_addr = mem.alloc_obj_rnd(0, 200, cur_desc, 4);
         
         // Check if allocation succeeded.
         if desc_addr != UNDEF {
            message(LOW,hex("Allocate Address: ",desc_addr," , ", cur_desc,", Mem Left:\n ",
             mem.mem_set));
         
            // Write the descriptor content to HDL memory.
            write_mem_obj cur_desc;
         } else {
             message(LOW,vt.text_style(LIGHT_RED,"Failed to alloc from from memory"));
         };
      };
   };
};

//----------------------------------------------------------------------
extend ex_c_bus_driver {
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is only {
      if op_item.direction == WRITE {
         sequence.write_int(op_item.address, op_item.get_data());
      } else {
         for i from 0 to op_item.get_num_of_bytes()-1 {
            result.add(sequence.read(op_item.address+i));
         };
      };
   };
};

'>
