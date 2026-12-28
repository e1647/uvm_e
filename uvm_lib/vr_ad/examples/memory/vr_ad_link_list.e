~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_link_list.e

Title       : Example of a linked list of descriptors

Created     : 2004
  
Modified    : 2015, making the RSD a Testflow domain

Description : This example shows how to create a linked list.
            
              For the sale of example - we do this in several phases
   
   +------------------+     +------------------+     +------------------+    
   |  D_PTR | NA_PTR  | --> |  D_PTR | NA_PTR  | --> |  D_PTR | NA_PTR  | --> 0
   +--------+---------+     +--------+---------+     +--------+---------+     
        |                        |                        |                  
        V                        V                        V                   
     +----------+             +----------+             +----------+           
     |  Data    |             |  Data    |             |  Data    |           
     +----------+             +----------+             +----------+            
   
   
              Defining the RSD as using Testflow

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
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;
import vr_ad/e/vr_ad_top;
import vr_ad/examples/vr_ad_cbus_config;

// Memory object for the entry
mem_obj_def EX_ENTRY {
   // Data is generated here but it is not a physical field!
   data                   : EX_DATA_ENTRY vr_ad_mem_obj; 
       keep data.data_size in [10..20];
   mem_fld !data_ptr      : uint(bits:32); // Pointer to allocated memory
   mem_fld !next_addr_ptr : uint(bits:32); // Pointer to the next entry
};

// Memory object for the data
mem_obj_def EX_DATA_ENTRY {
   data_size : uint;
   mem_fld data[data_size] : list of byte; 
};

// This struct encapsulate the Linked list. 
// It accepts a memory, min_addr and max_addr.
struct ex_linked_list {
   // Back-pointer to the memory
   mem: vr_ad_mem;              
   // Min address of the Linked list space
   min_addr : vr_ad_addr_t;      
   // Min address of the Linked list space
   max_addr : vr_ad_addr_t;
   // The linked list
   entries: list of EX_ENTRY vr_ad_mem_obj;
       keep soft entries.size() in [10..20];
   // A set for managing the address space for the linked list
   !entries_area : vr_ad_set;
   
   
   // allocate address spaces for thr linked list
   allocate_list() is {
      var prev              :  EX_ENTRY vr_ad_mem_obj;
      
      // Allocate area for the linked list.
      // All allocation for the list will be done within [min_addr..max_addr],
      // Therefor we "lock" this area by alloc_area(), and for each entry we 
      // use alloc_obj_rnd_from_set() using the entries_area set.
      entries_area = mem.alloc_area(min_addr,max_addr);
      
      // Allocate the address space and update the pointers
      for each (entry) in entries {
         var addr_ptr : vr_ad_addr_t;
         // Allocate space for the entry and update next_ptr
         addr_ptr =  
           mem.alloc_obj_rnd_from_set(min_addr, max_addr, entry,  entries_area, 1);
         if prev != NULL {
            prev.next_addr_ptr = addr_ptr; 
         };
         
         // Allocate space for data
         entry.data_ptr = 
           mem.alloc_obj_rnd_from_set(min_addr, max_addr, entry.data, entries_area, 1) ;
       
         // Update the e model
         entry.update_model();       // Entry object
         entry.data.update_model();  // Data object
         
         prev = entry;
      };
      
      // print a report
      for each (d) in entries {
         messagef(LOW,"Address: %08d, Size: %04d, Data Location: %08d, Next Entry: %s", 
          d.offset, d.data.data_size, d.data_ptr, d.next_addr_ptr);
      };

   };

   // Deallocate the list
   deallocate_list() is {
      for each (entry) in entries {
         mem.dealloc_obj_to_set(entry, entries_area) ;
         mem.dealloc_obj_to_set(entry.data, entries_area) ;
      };
      mem.dealloc_area(min_addr,max_addr);
   };
};

// Add the memory to the address map.
extend ex_c_bus_env {
   mem : vr_ad_mem;
       keep mem.size == 1000;
   
   connect_pointers() is also {
      addr_map.add_with_offset(0x100,mem);
   };
};

extend vr_ad_sequence_driver {
   !linked_list : ex_linked_list;
};

 
extend HARD_RESET MAIN vr_ad_sequence {
   body() @driver.clock is only {
      // Get a reference to the memory
      var mem       : vr_ad_mem = driver.addr_map.get_mem_by_address(0x100);

      // Generate the list.
      gen driver.linked_list keeping {
         .mem == mem;
         .min_addr == 100;
         .max_addr == 999;
      };
   };
};

extend MAIN_TEST MAIN vr_ad_sequence {
   body() @driver.clock is only {
      // allocate the list
      driver.linked_list.allocate_list();
   };
};

extend FINISH_TEST MAIN vr_ad_sequence {
   body() @driver.clock is only {
       // deallocate the list
       driver.linked_list.deallocate_list();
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


extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
