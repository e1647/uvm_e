~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_desc_table.e

Title       : Example of a descriptor table

Created     : 2004

Description : Modeling a table of descriptors
              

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

// Define a new descriptor type.
// Limitation: EX_DESC is a field in EX_DESC_TABLE, and
// coverage is not sampled for it.
mem_obj_def EX_DESC {
   mem_fld kind  : [A,B](bits:1);
   mem_fld data1 : uint(bits:31);
   mem_fld data2 : uint;
};

// Define a table of 16 descriptors.
mem_obj_def EX_DESC_TABLE {
   mem_fld descriptors[16] : list of EX_DESC vr_ad_mem_obj;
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
   desc_table : EX_DESC_TABLE vr_ad_mem_obj;
   keep for each (desc) in desc_table.descriptors {
      desc.data1 == index;
   };
   
   body() @driver.clock is only {
      // Get a reference to the memory.
      var mem : vr_ad_mem = driver.addr_map.get_mem_by_address(0x100);
      
      // Allocate address space for the table.
      var success : bool =  mem.alloc_obj(100, desc_table);
      
      // Update the e model memory.
      desc_table.update_model();
   };
};

//----------------------------------------------------------------------
extend ex_c_bus_driver {
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is also {
      if op_item.direction == WRITE {
         sequence.write_int(op_item.address, op_item.get_data());
      } else {
         for i from 0 to op_item.get_num_of_bytes() -1 {
            result.add(sequence.read(op_item.address+i));
         };
      };
   };
};

'>
