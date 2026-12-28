## UVC MSI mode checksum: 3573054276
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mem_imp.e

Title       : RAM - implementation 

Created     : 2003

Description : This file contains the implementation of the RAM model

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

#ifndef STANDARD_E {

import vr_ad_mem_api;

//----------------------------------------------------------------------
// Consecutive data is stored in a single memory node
//----------------------------------------------------------------------
struct vr_ad_mem_node {
   !offset : vr_ad_addr_t;
   !data : list of byte;
   
   get_offset() : vr_ad_addr_t is {
      return offset;
   };
   
   
   // Update a memory node
   // Move it to the vr_ad_mem
   
   // Read from a memory node
   fetch(min_byte : vr_ad_addr_t, size : vr_ad_addr_t) : list of byte is {
      var max_byte : vr_ad_addr_t = min(data.size(),min_byte + size) - 1;
      
      //result = data[min_byte..max_byte] but avoid create new list 
      result.resize((max_byte-min_byte)+1);
      for i from min_byte to max_byte {
          result[i-min_byte] = data[i];
      };
   };
};
// Implementation of sparse memory using sets:
// Memory element are hold in the mem_nodes key list.
// The "root" set holds the occupied spaces

extend vr_ad_mem {
   !mem_nodes         : list (key:offset) of vr_ad_mem_node;
   private !root      : vr_ad_set;
   private !p_ad      : list of vr_ad_base;
   private !access_path : vr_ad_group;
        attribute access_path deep_copy = reference;
   private !last_written_addr  : vr_ad_addr_t;
   private !last_written_data  : list of byte;
   private !is_xz_aware        : bool;
    
   // Direction of last access (read or write)
   !direction         : vr_ad_rw_t;  
   // Access kind. To be used in pre/post access hooks
   !access_kind   : vr_ad_access_t;
   !access_mask   : list of byte;
   // The hirarchical path of register files / maps of the current access
 
   init() is also {
       // Default value, when you "new" a memory
      has_checks = TRUE;
      addressing_width_in_bytes = 1;
      init_root_set();
   };
   
   short_name() : string is {
      return append(get_kind_string(),"-",
       str_split(vt.instance_to_string(me),"-").top());
       ///return vt.instance_to_string(me);
   };
   
   get_data(addr : vr_ad_addr_t, size : vr_ad_addr_t) : list of byte is {
      if read_default_value == ZERO {
         result.resize(size);
      } else if read_default_value == RANDOM { 
         gen result keeping {
            .size() == size;
         };
      };
   };
   
   set_xz_aware() is {is_xz_aware = TRUE};
   unset_xz_aware() is {is_xz_aware = FALSE}; 
   is_xz_aware():bool is {result = is_xz_aware}; 
    
    
   package init_root_set() is {
      root = new;
      root.set_size(VR_AD_ADDRESS_WIDTH);
      #ifndef VR_AD_USE_VR_SET {
      root.set_policy(RANDOM);
      };
      #ifdef VR_AD_USE_VR_SET {
      root.set_strategy(random);
      };
   };
   
   package get_size_of(node : vr_ad_mem_node) : vr_ad_addr_t is {
      return (div_round_up(node.data.size(), addressing_width_in_bytes));
   };
   
   package get_next(node : vr_ad_mem_node) : vr_ad_mem_node is {
      var cur_key : vr_ad_addr_t;
      // How do I know that it exist ? UNDEF
      cur_key = root.closest_from_above(node.get_offset()+get_size_of(node));
      if mem_nodes.key_exists(cur_key) {
         result = mem_nodes.key(cur_key);
      };
   };
    
   set_mem_direction(d:vr_ad_rw_t) is { 
       direction = d;
   };      
   
   // Merge_nodes()
   // The update method may fill holes between 2 (or more) mem nodes.
   // In such case we merge the nodes into one mem node.
   package merge_nodes(node : vr_ad_mem_node, next_node : vr_ad_mem_node, 
    addr : vr_ad_addr_t, size : vr_ad_addr_t, mask : list of byte) is {
      
      var data_end_addr : vr_ad_addr_t = addr + size / addressing_width_in_bytes;
      // While there is a node that intersect the range we wrote
      while next_node != NULL and next_node.get_offset() <= data_end_addr {
         var node_max_addr : vr_ad_addr_t = 
         next_node.get_offset() + get_size_of(next_node) - 1;
         // The excess of the data must be added
         // old data:       3, 4, 5
         //     data: 9, 8, 7
         // new data: 9, 8, 7, 4, 5 
         //                    ^^^^
         if node_max_addr > data_end_addr - 1 {
            -- node.update((data_end_addr-node.get_offset())*addressing_width_in_bytes, 
            --  next_node.data[data_end_addr-next_node.get_offset()..],{});
         };
         // When using mask, add the previous data
         if mask is not empty {
            
         };
         // Delete the node (the node was merged).
         mem_nodes.delete(mem_nodes.key_index(next_node.offset));
         next_node = get_next(next_node);
      };
   };
  
   // 
   get_next_masked_idx(mask : list of byte, s : int) : int is {
       result = mask.first_index(it == 0 and index > s and
        it % addressing_width_in_bytes == 0 and
        mask.size() > it+addressing_width_in_bytes and
        mask[it..it+addressing_width_in_bytes-1].sum(it) == 0);
   };  
 
   // Update()
   // 1. Check if address is "is_in_set()"
   // 2. Get key by closest_from_below.
   // 3. Use the key to fetch the node out of the list
   // 4. Merge nodes if needed
   package update_body(addr: vr_ad_addr_t,data :  list of byte, mask : list of byte, 
    parent : vr_ad_group, do_side_effect : bool, print_msgs : bool, 
    node_info : vr_ad_node_static_info) is {
      var cur_addr   : vr_ad_addr_t;
      var cur_key    : vr_ad_addr_t;
      var cur_node   : vr_ad_mem_node;
      var node_exist : bool;
             
      if data is empty {
         return;  // Empty data may cause an error, it should do nothing
      };

      set_mem_direction(WRITE);
      
      // Check if data is not aligned with the width, pad with 0
      // if necessary.
      var data_align : uint = data.size() % addressing_width_in_bytes;
      if data_align != 0 {
         var temp_list : list of byte;
         temp_list.resize(addressing_width_in_bytes - data_align);
         data = data.copy();  // not to add to the origin list
         data.add(temp_list);
      };
      var cur_data : list of byte = data;
      
      if mask is not empty {
         if mask.size() < data.size() {
            mask = mask.copy(); 
            mask.resize(data.size(),TRUE,0xff,TRUE);
         } else if mask.size() > data.size() {
            mask = mask[0.. data.size()-1]
         };
      };
      var cur_mask : list of byte = mask;
      
      var data_idx_start : int = 0;
      var data_idx_end   : int = -1;
      var no_mask        : bool;
      
      repeat {
         // If the mask is not empty divide the updata to several slices
         // so data that is masked out will not be updated or initialized..
         if mask is not empty {
            data_idx_start = cur_mask.first_index(it != 0 and index > data_idx_end);
            if data_idx_start == -1 {break};
            // Must start from the width alignment
            data_idx_start = data_idx_start - data_idx_start % addressing_width_in_bytes;
            if addressing_width_in_bytes == 1 {
               data_idx_end = cur_mask.first_index(it == 0 and index > data_idx_start);
            } else {
               data_idx_end = get_next_masked_idx(cur_mask,data_idx_start);
            };
            if data_idx_end == -1 {data_idx_end = cur_data.size() };
            addr = last_written_addr + 
              data_idx_start / addressing_width_in_bytes;
            data = cur_data[data_idx_start..data_idx_end-1];
            mask = cur_mask[data_idx_start..data_idx_end-1];
         } else {
            no_mask = TRUE;
         };
         
         if root.is_in_set(addr) {
            node_exist = TRUE;
            cur_addr = addr;
         } else {
            if addr != 0 and root.is_in_set(addr-1) {
               node_exist = TRUE;
               cur_addr = addr - 1;
            } else {
               node_exist = FALSE;
            };
         };
         
         if node_exist {
            // Address: 0x0         --->          0xffff
            // old data:    |-------|   |-------|
            // new data:        |---------|
            cur_key = root.closest_from_below(cur_addr);
            cur_node = mem_nodes.key(cur_key);
            node_update(cur_node, (addr-cur_key)*addressing_width_in_bytes,data, mask);
         } else {
            // Address: 0x0         --->          0xffff
            // old data:    |-------|   |-------|
            // new data:  |------|
            cur_node = new vr_ad_mem_node with {
               .offset = addr;
            };
            node_update(cur_node, 0,data, mask);
            mem_nodes.add(cur_node);
         };
         root.add_segment(addr,addr + div_round_up(data.size(),
          addressing_width_in_bytes)-1);
      } until no_mask or data_idx_end == cur_data.size() - 1;
   };
   
   // Fetch()
   package fetch_body(addr : vr_ad_addr_t, size : uint, parent : vr_ad_group, 
    do_side_effect : bool, print_msgs : bool, node_info : vr_ad_node_static_info) : list of byte is {
      var cur_addr : vr_ad_addr_t = addr;
      var cur_key : vr_ad_addr_t = root.closest_from_above(cur_addr);
       
      var in_set : bool = root.is_in_set(cur_addr);
      var cur_node : vr_ad_mem_node = mem_nodes.key(cur_key);
      var pad_size : vr_ad_addr_t;
      var data_end_addr : vr_ad_addr_t = addr + size / addressing_width_in_bytes;
      
       
       set_mem_direction(READ); 
       
       
       // THIS FIX SEEMS TO BE WRONG
       // (CCMPR01398944 )
       // unaligned address got us to the next node, by mistake.
       // also - is_in_set returns FALSE.
'>
         if !in_set {
           var cur_key1 : vr_ad_addr_t = root.closest_from_below(cur_addr);
           
           if cur_key1 != cur_key {
               // try taking the below node
               var cur_node1 : vr_ad_mem_node = mem_nodes.key(cur_key1);
               
               if cur_node1 != NULL {
                   
                   if  addr >= cur_node1.get_offset() {
                       var max_addr := cur_node1.get_offset()+(cur_node1.data.size()-1)/addressing_width_in_bytes;
                       if  addr <= max_addr {
                           
                           // all data is in this node, simple implementation
                           cur_node = cur_node1;
                           // handling un aligned address
                           result.add(cur_node.fetch((cur_addr-cur_node.offset),
                                                     size-result.size()));           
                       };
                   };
               };
           };
       };

<'    
      while result.size() < size {

          if in_set {
               result.add(cur_node.fetch((cur_addr-cur_node.offset)*addressing_width_in_bytes,
                                      size-result.size()));

              if result.size() >= size {
                  break;
              };
             
              cur_addr = cur_node.get_offset() + get_size_of(cur_node);
              cur_node = get_next(cur_node);
              in_set = FALSE; 
          } else {
              // cur_node points to the next node or NULL
              var pad_size_in_addrs : vr_ad_addr_t = cur_node != NULL ?
                min(cur_node.offset-cur_addr,data_end_addr - cur_addr)  :
                data_end_addr - cur_addr;
              pad_size = pad_size_in_addrs * addressing_width_in_bytes;
              
              // The last loop
              if data_end_addr == pad_size_in_addrs + cur_addr {
                  pad_size += size % addressing_width_in_bytes;
              }; 
              var temp_list : list of byte = get_data_wrap(cur_addr,pad_size,result.size());
              if temp_list.size() < pad_size {
                  temp_list.resize(pad_size,TRUE,0,TRUE);
              };
              update_body(cur_addr, temp_list,{},parent,FALSE,FALSE,NULL);
              result.add(temp_list);
              
              if result.size() >= size {
                  break;
              }; 
              
              cur_addr = cur_node != NULL ? cur_node.offset : cur_addr;
              in_set = TRUE;
          }; // in_set
      }; // while result.size() < size 
       result.resize(size, TRUE, 0 , TRUE);
   };
   
   
    
    get_data_wrap(addr : vr_ad_addr_t,size : uint, cur_idx : uint) : list of byte is {
      if access_kind == COMPARE and not compare_non_initialized_areas {
         result = last_written_data[cur_idx..cur_idx+size-1];
      } else {
         result = get_data(addr,size);
      };
   };
   
   
   get_err_msg(map_vals : list of byte, bus_vals : list of byte) : string is  {
        var mismatch_idx : uint = map_vals.first_index(it != bus_vals[index]);
        result = append(
          " Value in Memory Map does not match value read on bus\n",
          "Addr: ",hex(get_access_offset()+mismatch_idx), " in memory ", me,"\n",
          "Memory map value: ",hex(map_vals[mismatch_idx]),", Bus value: ", 
          hex(bus_vals[mismatch_idx]));
    };

   
   // Compare_and_update()
   // Reads from the e model, compares it with a given list of byte and
   // if necessary updates the e model
   package compare_and_update_body(addr : vr_ad_addr_t, data : list of byte,
    parent : vr_ad_group, do_side_effect : bool, print_msgs : bool, 
    do_update : bool, node_info : vr_ad_node_static_info) : bool is {
      var map_list : list of byte = 
      fetch_body(addr,data.size(),parent,TRUE,FALSE,node_info);
      assert map_list.size() <= data.size();
      
      result = TRUE;
      if map_list != data[..map_list.size()-1] {
         var mismatch_idx : uint = map_list.first_index(it != data[index]);
                  
         if has_checks == FALSE or get_access_path().has(it.has_checks == FALSE) {
             if global.vr_ad_old_message() {
                 vr_ad_message(NONE, get_err_msg(map_list,data));
             } else {
                 vr_ad_msg_info(NONE, "Mismatch in data", me, get_err_msg(map_list,data));
             };
         } else {
            dut_error("ERR_VR_AD01:", get_err_msg(map_list,data));
         };
         result = FALSE;
         // Update the memory:
         if do_update {
            update_body(addr, data[..map_list.size()-1],{},parent,FALSE,FALSE,NULL);
         };
      };
   };
   
   node_update(cur_node : vr_ad_mem_node, min_byte : vr_ad_addr_t,
    ndata : list of byte, mask : list of byte) is {
      var total_num_of_bytes_in_new_node : vr_ad_addr_t = 
          max(cur_node.data.size(),min_byte+ndata.size());
      var num_of_bytes_to_change : int = 
          min(ndata.size(), cur_node.data.size() - min_byte);
      var cur_node_end_addr : vr_ad_addr_t;
      var cur_idx : uint;
      
      // Change the contenet of an existing data
      if mask is empty {
         for i from 0 to num_of_bytes_to_change - 1  {
            cur_node.data[i+min_byte] = ndata[i];
         };
      } else { // Update with mask
         -- Check that mask size equals data size
         assert mask.size() == ndata.size();
            
         for i from 0 to num_of_bytes_to_change - 1 {
            cur_node.data[i+min_byte] = 
            (cur_node.data[i+min_byte] & ~mask[i] | 
             ndata[i] & mask[i]);
         };
      };
      cur_idx = num_of_bytes_to_change;
      
      // Add the new data, merge nodes if necessary
      var in_node : bool;
      var next_node : vr_ad_mem_node; 
      while cur_node.data.size() < total_num_of_bytes_in_new_node {
         var left_bytes_to_add : uint = 
           total_num_of_bytes_in_new_node - cur_node.data.size();
         if in_node {
            num_of_bytes_to_change = 
              min(next_node.data.size(), left_bytes_to_add);
            if mask is empty {
               for i from 0 to num_of_bytes_to_change - 1 {
                  cur_node.data.add(ndata[cur_idx+i]);
               };
            } else {
               for i from 0 to num_of_bytes_to_change - 1 {
                  cur_node.data.add(ndata[cur_idx+i] & mask[cur_idx+i] |
                   next_node.data[i] & ~mask[cur_idx+i]);
               };
            };
            // If there is a tail from the node, add it
            if next_node.data.size() > left_bytes_to_add {
               cur_node.data.add(next_node.data[num_of_bytes_to_change..]);
            };
            mem_nodes.delete(mem_nodes.key_index(next_node.offset));
            in_node = FALSE;
         } else {
            next_node = get_next(cur_node);
            cur_node_end_addr = cur_node.get_offset() + 
            cur_node.data.size() / addressing_width_in_bytes - 1;
            var num_of_bytes_to_next_node : vr_ad_addr_t = 
              next_node == NULL ? ~0 :
              (next_node.get_offset() - cur_node_end_addr - 1) * 
              addressing_width_in_bytes;
            num_of_bytes_to_change = 
              min(num_of_bytes_to_next_node, left_bytes_to_add);
            if mask is empty {
               for i from 0 to num_of_bytes_to_change - 1 {
                  cur_node.data.add(ndata[cur_idx+i]);
               };
            } else {
               for i from 0 to num_of_bytes_to_change - 1 {
                  cur_node.data.add(ndata[cur_idx+i] & mask[cur_idx+i]);
               };
            };
            in_node = TRUE;
         };
         cur_idx += num_of_bytes_to_change;
      };
      
      // Need a merge if cur_node touches now the next node
      cur_node_end_addr = cur_node.get_offset() + 
        cur_node.data.size() / addressing_width_in_bytes - 1;
      if next_node != NULL and next_node.offset == cur_node_end_addr + 1 {
         cur_node.data.add(next_node.data);
         mem_nodes.delete(mem_nodes.key_index(next_node.offset));
      };
   };
   
   clear() is {
      mem_nodes.clear();
      root.clear();
   };
   
   reset() is {
      clear();
   };
   
   // Update parent item
   package update_parent_ad(ad_item : vr_ad_base) is {
      if not p_ad.has(it == ad_item) {
         p_ad.add(ad_item);
      };
   };
   
   get_size() : int(bits:*) is {
      return size;
   };
   
   get_kind_string() : string is {
      result = kind.as_a(string);
   };
   
   write_backdoor(offset : vr_ad_addr_t, data : list of byte, mask : bool = FALSE) is {
      var path_name : string;
      var cur_data  : list of byte;
      var min_index : vr_ad_addr_t;
      var max_index : vr_ad_addr_t;
      assert backdoor_path != ""
        else error("Empty HDL path.\n",
         "Cannot write backdoor memory ",me);
      // Write full memory lines
      for i from 0 to div_round_up(data.size(),addressing_width_in_bytes)-1 {
         path_name = append(backdoor_path,"[",dec(offset+i),"]");
         min_index = i * addressing_width_in_bytes;
         if min_index + addressing_width_in_bytes <= data.size() {
            max_index = min_index + addressing_width_in_bytes-1;
            cur_data = data[min_index..max_index];
         } else {
            cur_data = '(path_name)';
            var bit_min_index : uint = data.size()-min_index-1;
            cur_data[0..bit_min_index] = data[min_index..data.size()-1];
         };
         '(path_name)' = cur_data;
      };
   };
   
   read_backdoor(offset : vr_ad_addr_t, len : vr_ad_addr_t) : list of byte is {
      var path_name : string;
      var temp_data : list of byte;
      assert backdoor_path != ""
        else error("Empty HDL path.\n",
         "Cannot read backdoor memory ",me);
      for i from 0 to div_round_up(len ,addressing_width_in_bytes)-1 {
         path_name = append(backdoor_path,"[",dec(offset+i),"]");
         temp_data = '(path_name)';
         result.add(temp_data);
      };
      while result.size() > len {
         compute result.pop();
      };
       
      if is_xz_aware() {
          warn_xz_from_backdoor_read(offset,len);
      };    
   };
    
   warn_xz_from_backdoor_read(offset : vr_ad_addr_t, len : vr_ad_addr_t) is {
       var x_data:list of byte = get_x_bits(offset,len);
       var z_data:list of byte = get_z_bits(offset,len);
       
       if x_data.has(it!=0) {
           if global.vr_ad_old_message() {
               message(MEDIUM, "Memory ", me, " has X values in backdoor read in the following bits: ", bin(x_data));
           };
           
           vr_ad_msg_info(MEDIUM, "Memory has X values", me,
                          append("Memory ", me, " has X values in backdoor read in the following bits: ", bin(x_data)));
           
           emit x_value_read;
       };
       
       if z_data.has(it!=0) {
           if global.vr_ad_old_message() {
               message(MEDIUM, "Memory ", me, " has Z values in backdoor read in the following bits: ", bin(x_data));
           };
           
           vr_ad_msg_info(MEDIUM, "Memory has Z values", me,
                          append("Memory ", me, " has Z values in backdoor read in the following bits: ", bin(x_data)));
           
           emit z_value_read;
       };
   };
    
   has_x_or_z(offset : vr_ad_addr_t, len : vr_ad_addr_t):bool is {
       result = get_x_bits(offset,len).has(it!=0)
         or get_z_bits(offset,len).has(it!=0);
   };
    
   get_x_bits(offset : vr_ad_addr_t, len : vr_ad_addr_t):list of byte is {
       var path_name : string;
       var temp_data : list of byte; 
       
       assert backdoor_path != ""
       else error("Empty HDL path.\n",
                  "Cannot read backdoor memory ",me);
       for i from 0 to (len / addressing_width_in_bytes) {
           path_name = append(backdoor_path,"[",dec(offset+i),"]");
           temp_data = '(path_name)@x';
           result.add(temp_data);
       };
       while result.size() > len {
           compute result.pop();
       };
   };
    
   get_z_bits(offset : vr_ad_addr_t, len : vr_ad_addr_t):list of byte is {
       var path_name : string;
       var temp_data : list of byte; 
       
       assert backdoor_path != ""
       else error("Empty HDL path.\n",
                  "Cannot read backdoor memory ",me);
       for i from 0 to (len / addressing_width_in_bytes) {
           path_name = append(backdoor_path,"[",dec(offset+i),"]");
           temp_data = '(path_name)@z';
           result.add(temp_data);
       };
       while result.size() > len {
           compute result.pop();
       };
   }; 
   
   is_valid(addr : vr_ad_addr_t) : bool is {
      result = root.is_in_set(addr);
   };
   
   has_width() : bool is {
      return TRUE;
   };
   
   get_width() : uint is{
      result = addressing_width_in_bytes;
   };
   
   update_access_info(kind : vr_ad_access_t, offset : vr_ad_addr_t, 
    data : list of byte, mask : list of byte ,parent : vr_ad_group) is {
      access_kind   = kind;
      last_written_data  = data;
      last_written_addr = offset;
      access_mask = mask;
      access_path   = parent;
   };
   
   get_access_kind() :  vr_ad_access_t is {
      result = access_kind;
   };
   
   get_access_offset() :  vr_ad_addr_t is {
      result = last_written_addr;
   };
   
   get_access_data() :  list of byte is {
      result = last_written_data;
   };
   
   get_access_parent() :  vr_ad_group is {
      result = access_path;
   };
   
   get_access_mask() : list of byte is {
      result = access_mask;
   };
};
   
extend vr_ad_group {
   get_mem_by_address(addr : vr_ad_addr_t) : vr_ad_mem is {
      var ad_item : vr_ad_base = get_by_address_r(addr);
      if ad_item != NULL {
         result = ad_item.as_a(vr_ad_mem);
      };
   };
   
   // get all memories of the specified kind
   get_mems_by_kind(kind : vr_ad_mem_kind) : list of vr_ad_mem is {
      for each (n) in ad_nodes {
         if n.ad_item is a vr_ad_mem (m) and m.kind == kind { 
            if not result.has(it == m) {
               result.add(m)
            };
         } else {
            if n.ad_item is a vr_ad_group (g) {
                result.add(g.get_mems_by_kind(kind));
            };
         };
      };
    };
   
   // get a memory by its kind, if there are more than one memory
   // of the same kind, an error will be issued
   get_mem_by_kind(kind : vr_ad_mem_kind) : vr_ad_mem is {
      var result_list : list of vr_ad_mem = get_mems_by_kind(kind);
      if result_list.size() == 1 {
         result = result_list[0];
      } else {
         error("Memory kind ",kind," not exist or not unique in ",me,
          " cannot perform get_mem_by_kind()");
      };
   };
   
   get_all_mems() : list of vr_ad_mem is {
      for each (n) in ad_nodes {
          if n.ad_item is a vr_ad_mem (m) {
             result.add(m)
          } else {
             if n.ad_item is a vr_ad_group (g) {
                result.add(g.get_all_mems());
             };
          };
      };
   };
};

//----------------------------------------------------------------------
// Memmory Access Macros:
//----------------------------------------------------------------------

// #ifndef STANDARD_E {
//----------------------------------------
// Write mem 
//     write_mem 0x1000 0xaabbccdd;
//----------------------------------------
define <vr_ad_write_mem_value'action> "[vr_ad_]write_mem <addr'exp> <data'exp>[ <mask'exp>]" as {
   do_write_mem(<addr'exp>, pack(packing.low,<data'exp>), 
    pack(packing.low,<mask'exp|0x0>), source_location());
};

//----------------------------------------
// Write mem with op constraints
//     write_mem {.backdoor} 0x1000 0xaabbccddd; 
//----------------------------------------
define <vr_ad_write_mem_op'action> "[vr_ad_]write_mem <gen_op'block> <addr'exp> <data'exp>[ <mask'exp>]" as {
   do mem_op keeping {
      .direction == WRITE;
      .source_location == source_location();
      .data == pack(packing.low,<data'exp>);
      .address == <addr'exp>;
      for it <gen_op'block>;
   };
};

//----------------------------------------
// Read mem
//    read_mem 0x1000 4;
//----------------------------------------
define <vr_ad_read_mem_value'action> "[vr_ad_]read_mem <addr'exp> <data'exp> <size'exp>" as {
   <data'exp>.clear();
   do_read_mem2( <addr'exp>,<size'exp>, <data'exp>, source_location());
};

//----------------------------------------
// Read mem with op constraints
//    read_mem {.backdoor} 0x1000 4;
//----------------------------------------
define <vr_ad_read_mem_op'action> "[vr_ad_]read_mem <gen_op'block> <addr'exp> <data'exp> <size'exp>" as {
   <data'exp>.clear();
   do mem_op keeping {
      .direction == READ;
      .source_location == source_location();
      .address == <addr'exp>;
      .num_of_bytes == <size'exp>;
      .data.size() == 0;
      for it <gen_op'block>;
   };
   <data'exp> = mem_op.data;
};

extend vr_ad_sequence {
   do_write_mem(addr : vr_ad_addr_t, data : list of byte, 
    mask : list of byte, src : string)  @driver.clock is {
      do mem_op keeping {
         .direction == WRITE;
         .source_location == src;
         .address == addr;
         .data == data;
      };
   }; 
   
   do_read_mem(addr : vr_ad_addr_t, num_of_bytes : vr_ad_addr_t, 
    src : string ) : list of byte @driver.clock is {
      do mem_op keeping {
         .direction == READ;
         .source_location == src;
         .address == addr;
         .data.size() == 0;
         .num_of_bytes == num_of_bytes; 
      };
      return mem_op.data;
   }; 
   
   do_read_mem2(addr : vr_ad_addr_t, num_of_bytes : vr_ad_addr_t, 
    data : *list of byte, src : string ) @driver.clock is {
      do mem_op keeping {
         .direction == READ;
         .source_location == src;
         .address == addr;
         .data.size() == 0;
         .num_of_bytes == num_of_bytes; 
      };
      data = mem_op.data;
   }; 
};
} #else {
    define <vr_ad_write_mem_value'action> "[vr_ad_]write_mem <addr'exp> <data'exp>[ <mask'exp>]" as {
       {};
    };
    define <vr_ad_write_mem_op'action> "[vr_ad_]write_mem <gen_op'block> <addr'exp> <data'exp>[ <mask'exp>]" as {
      {};
   };
   define <vr_ad_read_mem_value'action> "[vr_ad_]read_mem <addr'exp> <data'exp> <size'exp>" as {
      {};
   };
   define <vr_ad_read_mem_op'action> "[vr_ad_]read_mem <gen_op'block> <addr'exp> <data'exp> <size'exp>" as {
      {};
   };
   
   // Bypass eAnalyzer error, running with STANDARD_E
   extend sys {
      check() is also {
         check that TRUE
         else dut_error("ERR_VR_AD01");
      };
   };
};

'>
