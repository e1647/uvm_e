## UVC MSI mode checksum: 2144892917
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_map_imp.e

Title       : Register model - Address map and register file implementation 

Created     : 2003

Description : This file contains the implementation of the register model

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

// vr_ad_reg_file
extend vr_ad_reg_file {
   post_generate() is first {
      add_registers();
   };
   // get the size of the item
   get_size() : int(bits:*) is {
      result = size;
   };
   
   get_kind_string() : string is {
      result = kind.as_a(string);
   };
   
   // get all regs
   get_all_regs() : list of vr_ad_reg is {
      for each (n) in ad_nodes {
         if n.ad_item is a vr_ad_reg (r) {
            result.add(r)
         } else {
            if n.ad_item is a vr_ad_group (g) {
               result.add(g.get_all_regs());
            };
         };
      };
   };
   
   // get all reg files
   get_all_reg_files() : list of vr_ad_reg_file is {
      result.add(me);
      for each (n) in ad_nodes {
         if n.ad_item is a vr_ad_group (g) {
            result.add(g.get_all_reg_files());
         };
      };
   };
   
   // Set the name of the sequence to be used when accessing a register in 
   // this (unmapped) register file
   set_indirect_seq_name(kind : vr_ad_sequence_kind) is {
      indirect_seq_name = kind;
      for each (r) in get_all_regs() {
          r.static_info.indirect_info.add(me);
      };
   };
   
   add_item_to_parent(ad_item : vr_ad_base, addr : vr_ad_addr_t, 
    is_first : bool) is {
      for each (p) in p_ad { 
         var g         := p.as_a(vr_ad_group);
         var base_addrs := g.get_address_by_instance(me);
         assert base_addrs.size() != 0
           else error("Address map inconsistency.\n",
            "Cannot locate ", me," in ",p);
         g.add_item_to_parent(ad_item,base_addrs[0]+addr, FALSE);
      };
   };
};

// vr_ad_map
extend vr_ad_map {
   private !check_set_is_local : bool;
   
   // get the size of the item
   get_size() : int(bits:*) is {
      if size == 0 {
         result = 1 << VR_AD_ADDRESS_WIDTH;
      } else {
         result = size;
      };
   };
   
   get_kind_string() : string is {
      result = kind.as_a(string);
   };
   
    
    
    set_address_mask(mask : vr_ad_addr_t) is {
        addr_mask = mask;
    };
    get_address_mask() : vr_ad_addr_t is {
        result = addr_mask;
    };
    
   add_item_to_parent(ad_item : vr_ad_base, addr : vr_ad_addr_t, 
    is_first : bool) is {
      if not is_first {
         add_to_addr_map_internal(ad_item,me,addr);
      };
      for each (p) in p_ad {
         var g         := p.as_a(vr_ad_group);
         var base_addrs := g.get_address_by_instance(me);
         assert base_addrs.size() != 0
           else error("Address map inconsistency.\n",
            "Cannot locate ", me," in ",p);
         g.add_item_to_parent(ad_item,base_addrs[0]+addr, FALSE);
      };
   };
   
   // get all registers
   get_all_regs() : list of vr_ad_reg is {
      result.resize(reg_list.size());
      for each (r) in reg_list {
         result[index] = r.as_a(vr_ad_reg);
      };
   };
   
   // get all register files
   get_all_reg_files() : list of vr_ad_reg_file is {
      result = reg_file_list;
   };

   // get items by kind
   get_reg_by_kind(kind : vr_ad_reg_kind) : vr_ad_reg is only {
      var result_list : list of vr_ad_reg = get_regs_by_kind(kind);
      if result_list.size() == 1{
         result = result_list[0];
      } else {
         error("Register kind ",kind," does not exist or is not unique in ",me,
          ". Cannot perform get_reg_by_kind()");
      };
   };
   
   // Get all registers of the specified kind
   get_regs_by_kind(kind : vr_ad_reg_kind) : list of vr_ad_reg is only {
      for each (r) in reg_list.all(.kind == kind) {
         result.add(r.as_a(vr_ad_reg));
      };
   };
   
   // get address of instance
   get_address_by_instance(ad_item : vr_ad_base) : list of vr_ad_addr_t is only {
      if ad_item is a vr_ad_reg_base (r){
         result = r.static_info.abs_addr.all(.map == me).address;
      } else {
         for each (n) in ad_nodes {
            if n.ad_item == ad_item {
               result.add(n.offset)
            } else {
               if n.ad_item is a vr_ad_group (g) {
                  result.add(g.get_address_by_instance(ad_item).apply((it+n.offset).as_a(vr_ad_addr_t)));
               };
            };
         };
      };
   };
   
    // get all register files of the specified kind
   get_reg_files_by_kind(kind : vr_ad_reg_file_kind) : list of vr_ad_reg_file is only {
      result = reg_file_list.all(.kind == kind);
   };
   
   // get a register file by its kind, if there are more than one register file
   // of the same kind, an error will be issued
   get_reg_file_by_kind(kind : vr_ad_reg_file_kind) : vr_ad_reg_file is only {
      var result_list : list of vr_ad_reg_file = get_reg_files_by_kind(kind);
      if result_list.size() == 1 {
         result = result_list[0];
      } else {
          error("Register file kind ",kind," does not exist or is not unique in ",me,
          ". Cannot perform get_reg_file_by_kind()");
      };
   };
   
   get_static_reg(kind : vr_ad_reg_kind, static_item : vr_ad_base, 
    address : vr_ad_addr_int, fail_on_err:bool = TRUE) : vr_ad_reg is {
      if address != UNDEF {
         result = get_reg_by_address(address);
      } else if static_item != NULL {
         if static_item is a vr_ad_group (g) {
            result = g.get_reg_by_kind(kind);
         } else {
            result = static_item.as_a(vr_ad_reg);
         };
      } else {
         var static_regs := get_regs_by_kind(kind);
         if static_regs.size() == 0 {
             if fail_on_err {
                 error("register of kind ",kind, " does not exist in ",
                       "the address map: ", me);
             } else {
                 return NULL;
             };
         };
         if static_regs.size() > 1 {
             if fail_on_err {
                 error("There are multiple registers of kind \"",kind,
                       "\" in ", me ," \nThe exact instance should be ",
                       "specified when you use the \"write_reg\" or \"read_reg\" syntax. ",
                       "See user guide: \"Writing to a specific instance of a ",
                       "Register\"");
             } else {
                 return NULL;
             };
         };
         result = static_regs[0];
      };
   };
   
   package add_to_addr_map_internal(ad_item : vr_ad_base, from_map: vr_ad_base, 
    addr : vr_ad_addr_t) is {
      // It is done here because a reg_file can be indirectly 
      // accessed the reg_list must be updated anyway  
      if ad_item is a vr_ad_reg (r) {
         add_to_reg_list(r);
         r.update_address(addr, from_map);
      };
      
      if ad_item is a vr_ad_group (g) {
         
         if ad_item is a vr_ad_reg_file (regf) {
            if not reg_file_list.has(it == regf) {
               reg_file_list.add(regf);
            };
         };
         for each (node) in g.ad_nodes {
            assert node.ad_item != me
            else error("Address map inconsistency.\n",
             "Cannot add ",node.ad_item," to ",me,", it already contains ",
             me);
            add_to_addr_map_internal(node.ad_item, from_map, addr+node.offset);
         };  
      };
   }; 
   // add a reg_file to reg_file_list
   add_unmapped_item(reg_file : vr_ad_reg_file) is {
      reg_file.indirect_in_maps.add(me);
      add_to_addr_map_internal(reg_file,reg_file,0);
   };
   
   // add a register to reg_list
   package add_to_reg_list(reg : vr_ad_reg_base) is {
      if not reg_list.key_exists(reg) {
         reg_list.add(reg);
      };
   };
   
   // add item to ad_map
   // allocate address for an item and add it to the ad_map with
   // the allocated address
   add_to_addr_map(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t,
    ad_item : vr_ad_base, alignment : vr_ad_addr_t) : vr_ad_addr_t is {
      var item_width : vr_ad_size_t = ad_item.has_width() ? ad_item.get_size() :
      global.vr_ad_manager.div_round_up(ad_item.get_size(), get_addr_width_in_bytes());
      if item_width == 0 {
         error("The size of item ",ad_item,
          " is 0. Add a constraint to specify the correct size");
      };
      var alloced_set := alloc_from_set(free_addrs,min_addr,max_addr,
       item_width,item_width,alignment == UNDEF ? addr_alignment : alignment);
      if alloced_set == NULL {
         return UNDEF;
      };
      var alloced_addr := alloced_set.get_address();
      occupied_addrs = union(occupied_addrs,alloced_set);
      add_segment(occupied_addrs,alloced_set.get_address(),alloced_set.get_address()+ alloced_set.get_size()-1);
      if item_width > 1 {
         occupied_addrs_start.add_segment(alloced_addr,alloced_addr);
      };
      add_with_offset_internal(alloced_addr,ad_item);
      add_to_addr_map_internal(ad_item,me,alloced_addr);
      result = alloced_addr;
   };
   
   add_with_offset(addr : vr_ad_addr_t,ad_item : vr_ad_base) is also {
      // If address width is not 1 there must be a correction for
      // the size of the item.
      var item_width : vr_ad_size_t = ad_item.has_width() ? ad_item.get_size() :
      global.vr_ad_manager.div_round_up(ad_item.get_size(), get_addr_width_in_bytes());
      if item_width == 0 {
         error("The size of item ",ad_item,
          " is 0. Add a constraint to specify the correct size");
      };
       
       if calculate_size_when_adding {
           // in this mode, vr_ad_map.size is not constrained in advance.
           // when adding an item to it - we extend the size (if required)
           if ad_item is a vr_ad_group (g) {
               me.size = max (me.size, addr + g.size);
           };
       };
       
      var alloced_set := 
      alloc_from_set(free_addrs,addr,addr+item_width - 1,
       item_width, item_width, 1);
      if alloced_set == NULL {
         error("Could not allocate addresses for -",ad_item); 
      };
      add_segment(occupied_addrs,addr,addr+item_width - 1);
      -- occupied_addrs = union(occupied_addrs,alloced_set);
      var alloced_addr := alloced_set.get_address();
      if item_width > 1 {
         occupied_addrs_start.add_segment(alloced_addr,alloced_addr);
      };
      add_to_addr_map_internal(ad_item,me,alloced_addr);
   };
  
   // Update parents about the item remove
   remove_update(ad_item : vr_ad_base, g : vr_ad_group) is only {
      remove_from_lists(ad_item, g);
      for each (p) in p_ad {
         p.as_a(vr_ad_group).remove_update(ad_item,g);
      };
   };
   
   // Remove the item from the internal lists
   remove_from_lists(ad_item : vr_ad_base, g : vr_ad_group) is {
      if ad_item is a vr_ad_reg (r) {
         var abs_addr :=  r.get_list_of_abs_addr();
         for i from abs_addr.size()-1 down to 0 {
            if abs_addr[i].map == me {
               if not is_path_exists(abs_addr[i].address,r) {
                   abs_addr.delete(i);
               };
            };
         };
         if r.get_abs_addrs(me) is empty {
            var idx := reg_list.key_index(r);
            if idx != UNDEF {
                reg_list.delete(idx);
	    };
         };
      } else if ad_item is a vr_ad_group (g) {
         var all_regs : list of vr_ad_reg = g.get_all_regs();
         var all_files : list of vr_ad_reg_file = g.get_all_reg_files();
         for each (r) in all_regs {
            remove_from_lists(r,g);
         };
         for i from reg_file_list.size()-1 down to 0 {
            if reg_file_list[i] in all_files {
               reg_file_list.delete(i);
            };
         };
      };
   };
   
   // Remove the item
   remove(ad_item : vr_ad_base)  is only {
      var n : vr_ad_node;
      for i from ad_nodes.size()-1 down to 0 {
         n = ad_nodes[i];
         if n.ad_item == ad_item {
            ad_nodes.delete(i);
            add_segment(free_addrs,n.offset,n.offset_end);
             var region := 
              alloc_from_set(occupied_addrs,n.offset,n.offset_end,n.size,
               n.size,1);
            if n.size == 1 {
               region =
               alloc_from_set(occupied_addrs_start,n.offset,n.offset,1,1,1);
            };
         } else {
            if n.ad_item is a vr_ad_group (g) {            
               g.remove(ad_item);
            };
         };
      };
      remove_update(ad_item, me);
   };
   
   // get a key for searching in ad_map
   package get_key(address : vr_ad_addr_t) : vr_ad_addr_t is {
      if ad_nodes.key_exists(address) {
         result = address;
      } else {
         var cur_node := 
         ad_nodes.first(it.offset < address and it.offset_end >= address);
         result = cur_node != NULL ? cur_node.offset : UNDEF;
        // else if occupied_addrs.is_in_set(address) {
        //    result = occupied_addrs_start.closest_from_below(address);
      };  
   };
   
   // lock an item that exist in ad_map
   lock_item(ad_item : vr_ad_base) : bool  is {
      var item_width : vr_ad_size_t = ad_item.has_width() ? ad_item.get_size() :
      global.vr_ad_manager.div_round_up(ad_item.get_size(), get_addr_width_in_bytes());
      var addrs : list of vr_ad_addr_t = get_address_by_instance(ad_item);
      if addrs.is_empty() {return FALSE};
      result = TRUE;
      for each (addr) in addrs {
         var region := alloc_from_set(lock_free,addr,
          addr+item_width -1, item_width,item_width, addr_alignment);
         if region == NULL {
            result = FALSE;
            break;
         };
      };
      if result == FALSE {
         for each (addr) in addrs {
            dealloc_addr_to_set(lock_free,addr,addr+item_width-1);
         };
      };
   };
   
   // release locked item
   release_item(ad_item : vr_ad_base)  is {
      var item_width : vr_ad_size_t = ad_item.has_width() ? ad_item.get_size() :
      global.vr_ad_manager.div_round_up(ad_item.get_size(), get_addr_width_in_bytes());
      var addrs : list of vr_ad_addr_t = get_address_by_instance(ad_item);
      for each (addr) in addrs {
         dealloc_addr_to_set(lock_free,addr,addr+item_width-1);
      };
   };
          
   alloc_from_set(set : vr_ad_set, min_addr : vr_ad_addr_t,
                  max_addr : vr_ad_addr_t, min_size : vr_ad_size_t, 
                  max_size : vr_ad_size_t, alignment : vr_ad_addr_t) : vr_ad_set is {
     
      max_size = max_size-1;
      min_size = min_size-1;
      var l := 
      set.random_span_general(min_size,max_size,min_addr,max_addr,alignment);
      if l is not empty {
         result = new vr_ad_set;
         result.set_size(VR_AD_ADDRESS_WIDTH);
         result.add_segment(l[0],l[1]);
         #ifndef VR_AD_USE_VR_SET {
         result.set_policy(set.get_policy());
         };
         #ifdef VR_AD_USE_VR_SET {
         result.set_strategy(set.get_strategy());
         };
      };
      if l.is_empty() {
         var al_param : string = append(min_addr,",",max_addr,",",
          min_size,",",max_size,",",alignment);
            message(VR_AD_ALLOC, LOW,
                    vt.text_style(LIGHT_RED," failed to alloc from set:"),
                    " \"",get_set_name(set),"\" in ", me,
                    ". (min_addr,max_addr,min_size,max_size,alignment) =  (",
                    al_param,")");
      } else {
         if vr_ad_manager.alloc_trace (){
            message(VR_AD_ALLOC,LOW,me," alloc ",result," from set: ",
             get_set_name(set)); 
         };
      };
   };
   
   dealloc_addr_to_set(set : vr_ad_set, min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
      set.add_segment(min_addr,max_addr);
      if vr_ad_manager.alloc_trace() {
         message(VR_AD_ALLOC,LOW,me," dealloc {",min_addr,"..",max_addr,
          "} to set: ",get_set_name(set));
      };
   };
   
  dealloc_to_set(set1 : vr_ad_set, set2 : vr_ad_set) is {
      set1.union(set2);
      if vr_ad_manager.alloc_trace() {
         message(VR_AD_ALLOC,LOW,me," dealloc ",set2," to set: ",
          get_set_name(set1)); 
      };
   };  
   
   add_segment(set : vr_ad_set, min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
      if check_set_is_local {
         assert set in get_all_sets()
         // I am using vt here only for printing the @ since I overide to_string()
         else error("Incorrect parameter.\n",
          "address map ",me," does not contain the set field - ",
          vt.instance_to_string(set));
      };
      set.add_segment(min_addr,max_addr);
   };
   
   is_in_set(set : vr_ad_set, addr : vr_ad_addr_t) : bool is {
      result = set.is_in_set(addr);
   };
   
   union(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is {
      result = set1.copy();
      result.union(set2);
      if vr_ad_manager.alloc_trace() {
         message(VR_AD_ALLOC,LOW,result," is a union of ",set1," and ",set2);
      };
   };
   
   intersect(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is {
      result = set1.copy();
      result.intersect(set2);
   };
   
   subtract(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is {
      result = set1.copy();
      result.subtract(set2);
   };
   
   // Init sets
   post_generate() is also {
      var up_bound : int(bits:*);
      up_bound = size;
      if size == 0 or size == (1<< VR_AD_ADDRESS_WIDTH) {
         up_bound = (1<< VR_AD_ADDRESS_WIDTH)-1;
      };
      add_segment(free_addrs,0 ,up_bound);
      add_segment(lock_free ,0 ,up_bound);
   };
   get_all_sets() : list of vr_ad_set is {
       var setl := get_all_set_fields();
       
       for each (f) in setl {
           if f.get_type() is a rf_list {
               var l:list of vr_ad_set = f.get_value(me).get_value().unsafe();
               for each in l {
                   result.add(it);
               };
           } else {
               result.add(f.get_value(me).get_value().unsafe());
           };
       };
   };
   package get_all_sets_names() : list of string is {
       var setl := get_all_set_fields();
       
       for each (f) in setl {
           if f.get_type() is a rf_list {
               var l:list of vr_ad_set = f.get_value(me).get_value().unsafe();
               for each in l {
                   result.add(append(f.get_name(),"[",dec(index),"]"));
               };
           } else {
               result.add(f.get_name());
           };
       };
   };
   package get_set_name(set : vr_ad_set) : string is {
       var setl := get_all_sets();
       var set_idx := setl.first_index(it==set);
       if set_idx != UNDEF {
           result = get_all_sets_names()[set_idx];
       };
   };
   
   // Internal method - return all set and list-of-set fields
   package get_all_set_fields():list of rf_field is {
       var set_t := rf_manager.get_type_by_name("vr_ad_set");
       var lset_t := rf_manager.get_type_by_name("list of vr_ad_set");
       
       result = rf_manager.get_exact_subtype_of_instance(me).get_fields().all(
           it.get_type() == set_t or it.get_type() == lset_t);
   };
    
    // Set alloc mode - random, first_fit, or best_fit
    #ifndef VR_AD_USE_VR_SET {
    set_alloc_mode(set : vr_ad_set, mode : vr_ad_set_strategy_type) is {
        set.set_policy(
            mode == random ? RANDOM        :
            mode == first_fit ? FIRST_FIT  :
            mode == last_fit ? LAST_FIT    :
            BEST_FIT);
    };
    };
    
    #ifdef VR_AD_USE_VR_SET {
    set_alloc_mode(set : vr_ad_set, mode : vr_set_strategy_type) is {
        set.set_strategy(mode);
    };       
    };
    
    // Returns all the free addresses in the map, including unoccupied areas
   // inside inner reg files/maps
    get_free_space():vr_ad_set is  {
        var free_space := new vr_ad_set with {
            .set_size(VR_AD_ADDRESS_WIDTH);
            .add_segment(0,get_size()-1);
        };
       
        var nonfree_space := new vr_ad_set with {
            .set_size(VR_AD_ADDRESS_WIDTH);
        };
       
        for each (n) in get_all_nodes() {
            if n.ad_item is not a vr_ad_group {
                nonfree_space.add_segment(n.offset,n.offset_end);
            };
        };
       
        free_space.subtract(nonfree_space);
       
        return free_space;
    };    
};
   
};
'>
