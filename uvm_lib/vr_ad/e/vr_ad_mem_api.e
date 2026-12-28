## UVC MSI mode checksum: 894250246
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mem_api.e

Title       : RAM - API

Created     : 2003

Description : This file contains the API for the RAM model

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2011 Cadence Design Systems, Inc.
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
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

<'
package vr_ad;

import vr_ad_api;

struct vr_ad_mem_obj like vr_ad_base {
   obj_kind : vr_ad_mem_obj_kind;
   event obj_access;
   
#ifndef VR_AD_NO_COVER {    
#ifndef VR_AD_NO_AUTO_COVER {    
   cover obj_access is {
       item obj_kind using per_instance,
         ignore = obj_kind == NONE;
       item direction : vr_ad_rw_t = get_direction();
       cross obj_kind, direction;
   };
};
};  
    
    
    event user_defined_mem_cover;
#ifdef VR_AD_USER_TIMED_COVER {    
    cover user_defined_mem_cover is {
       item obj_kind using per_instance,
         ignore = obj_kind == NONE;
       item direction : vr_ad_rw_t = get_direction();
       cross obj_kind, direction;  
    };
};
   // Returns the last access direction (READ/WRITE) 
   get_direction() : vr_ad_rw_t is empty; 
   // Returns the offset in the sparse memory
   get_address(map : vr_ad_map) : vr_ad_addr_t is empty;
   // Update the e model
   update_model() is empty;
   // Write backdoor to the HDL
   write_obj_val_backdoor() is empty;
    // Read backdoor from the HDL
   read_obj_val_backdoor() is empty;
   
   on access {
      emit obj_access;
   };
};

struct vr_ad_mem like vr_ad_base {
   // Memory kind
   #ifdef VR_AD_CONST_WHEN_ALL {
   const kind               : vr_ad_mem_kind;
   } #else {
   kind               : vr_ad_mem_kind;
   };
    
    // Memory size (end address - start address)
   size               : vr_ad_size_t;
       keep soft size == 0;
   // Memory HDL path for backdoor access.
   backdoor_path      : string;
   // Address width in bytes
   addressing_width_in_bytes      : uint;
       keep soft addressing_width_in_bytes == 1;
   // Disable error message from the compare method
   has_checks         : bool;
       keep soft has_checks == TRUE;
   // Control the returned value from uninitialized addresses
   read_default_value : vr_ad_mem_default_value_t;
       keep soft read_default_value == ZERO;
   // Control whether to compare areas that were not initialized
   compare_non_initialized_areas : bool;
       keep soft compare_non_initialized_areas == TRUE;
   // Default Set for allocating memory objects
   !mem_set           : vr_ad_set;

   // Returns whether the address in the memory is valid
   is_valid(addr : vr_ad_addr_t) : bool is empty;

   // Get memory object by address
   get_mem_obj_by_address(addr : vr_ad_addr_t) : vr_ad_mem_obj is empty;
   
   // Get memory objects list
   get_obj_list() : list of vr_ad_mem_obj is empty;
   
   // Allocate address space
   alloc_area(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) : 
      vr_ad_set is empty;
   
   // Allocate address space for a memory object
   alloc_obj(addr : vr_ad_addr_t, mem_obj : vr_ad_mem_obj) : bool is empty;
   
   // Allocate address space for a memory object 
   alloc_from_set(addr : vr_ad_addr_t, len : vr_ad_addr_t, set : vr_ad_set) :
     vr_ad_set is empty;
   
   // Allocate address space for a memory object using the specified set
   alloc_obj_from_set(addr : vr_ad_addr_t, mem_obj : vr_ad_mem_obj, 
     set : vr_ad_set) : bool is empty;
   
   // Allocate random address space for a memory object
   alloc_obj_rnd(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t,
    mem_obj : vr_ad_mem_obj, alignment : vr_ad_addr_t) : vr_ad_addr_t is empty;
   
   // Allocate random address space for a memory object using the specified set
   alloc_obj_rnd_from_set(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    mem_obj : vr_ad_mem_obj, set : vr_ad_set, alignment : vr_ad_addr_t) : 
     vr_ad_addr_t is empty;
   
   // Deallocate address space of a memory object
   dealloc_obj(mem_obj : vr_ad_mem_obj) is empty;
   
   // Deallocate address space of a memory object to the specified set
   dealloc_obj_to_set(mem_obj : vr_ad_mem_obj, set : vr_ad_set) is empty;
   
   // Dealloc area
   dealloc_area(min_addr: vr_ad_addr_t, max_addr : vr_ad_addr_t) is empty;
   
   // Hook method for changing the printed dut_error message.
   get_err_msg(map_vals : list of byte, bus_vals : list of byte) : 
     string is empty;
    
   // Whether backdoor read includes X/Z bits 
   has_x_or_z(offset : vr_ad_addr_t, len : vr_ad_addr_t):bool is undefined; 
   // X bits of the memory
   get_x_bits(offset : vr_ad_addr_t, len : vr_ad_addr_t):list of byte is undefined;
   // Z bits of the memory
   get_z_bits(offset : vr_ad_addr_t, len : vr_ad_addr_t):list of byte is undefined;
    
   event x_value_read;
   event z_value_read;  
   
 };

extend vr_ad_group {
   // Returns a memory instance according to the specified address
   get_mem_by_address(addr : vr_ad_addr_t) : vr_ad_mem is empty;
   // Get all memories of the specified kind
   get_mems_by_kind(kind : vr_ad_mem_kind) : list of vr_ad_mem is empty;
   // Get a memory by its kind, if there are more than one memory
   // of the same kind, an error will be issued
   get_mem_by_kind(kind : vr_ad_mem_kind) : vr_ad_mem is empty;
   // Get all memories
   get_all_mems() : list of vr_ad_mem is empty;
};
'>
