~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_circular_policy.e

Title       : Example of implementing a "circular policy"

Created     : 2004

Description : Implementing a circular policy: An incremental allocation of 
   address spaces. when no space is left, starts from the begining.
   
   The descriptor table is represented by a set (table_of_desc_set).
   The set is created by the alloc_area() method.
   Descriptor allocations are from the table_of_desc_set. Descriptors are 
   released when no more space can be allocated from the set.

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

// DMA activation registers.
extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   keep size == 10;
   post_generate() is also {
      reset();
   };
};

reg_def EX_DMA_ADDR EX_FILE 0x0 {
   reg_fld addr : uint(bits:32) : RW : 0;
};
reg_def EX_DMA_SIZE EX_FILE 0x4 {
   reg_fld size : uint(bits:32) : RW : 0;
};

// Define a new descriptor type.
// Note that the size of the descriptor depends on its kind.
mem_obj_def EX_DESC {
   mem_fld kind  : [A,B](bits:1) : cov;
   mem_fld data1 : uint(bits:31);
   mem_fld data2 : uint(bits:32);
   when B EX_DESC vr_ad_mem_obj {
      mem_fld data3 : uint;
   };
};

// Add the memory and the register file to the address map.
extend ex_c_bus_env {
   mem : vr_ad_mem;
       keep mem.size == 1000;
   reg_file : EX_FILE vr_ad_reg_file;
   
   connect_pointers() is also {
      addr_map.add_with_offset(0x100,mem);
      addr_map.add_with_offset(0xffff0000, reg_file);
   };
};

extend MAIN vr_ad_sequence {
   !cur_desc  : EX_DESC vr_ad_mem_obj;
   !releasable_desc_list : list of vr_ad_mem_obj;
   !addr_reg  : EX_DMA_ADDR vr_ad_reg;
   !size_reg  : EX_DMA_SIZE vr_ad_reg;
   
   body() @driver.clock is only {
      // Get a reference to the memory.
      var mem : vr_ad_mem = driver.addr_map.get_mem_by_address(0x100);
      // Allocate an area for the descriptor table.
      var table_of_desc_set : vr_ad_set = mem.alloc_area(0,80);
      var desc_addr : vr_ad_addr_t;
      
      // Set FIRST_FIT allocation policy.
      table_of_desc_set.set_policy(FIRST_FIT);

      // 10 DMA activations.
      for i from 1 to 10 {
         gen cur_desc keeping {
            .data1 == 1;
         };
         
         // Allocate an address space from the previously allocated area.
         desc_addr = 
           mem.alloc_obj_rnd_from_set(0, 80, cur_desc, table_of_desc_set, 1);
         
         // Circular policy: If allocation fails, release all objects
         // in the "releasable_desc_list" and start again
         if desc_addr == UNDEF {
            for each (d) in releasable_desc_list {
               mem.dealloc_obj_to_set(d, table_of_desc_set);
            };
            releasable_desc_list.clear();
            desc_addr = 
              mem.alloc_obj_rnd_from_set(0, 80, cur_desc, table_of_desc_set, 1);
         };
         
         message(LOW,"Addr: ",hex(desc_addr)," , ",cur_desc.kind, " ",
          cur_desc,", Set left: ", table_of_desc_set);
         
         // Update the e model.
         cur_desc.update_model();
                  
         // Activate the DMA.
         write_reg addr_reg val desc_addr;
         write_reg size_reg val cur_desc.get_size();  

         // Release the descriptor space when finished reading it.
         start release_descriptor(cur_desc);
      };
   };
   
   // Release the descriptor space when finished reading it.
   release_descriptor(desc : vr_ad_mem_obj) @driver.clock is {
      wait [10];
      releasable_desc_list.add(desc);
   };
};

//----------------------------------------------------------------------
extend ex_c_bus_driver {
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is also {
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
