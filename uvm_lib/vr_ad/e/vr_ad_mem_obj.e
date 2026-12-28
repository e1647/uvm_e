## UVC MSI mode checksum: 1603852111
more ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mem_obj.e

Title       : Memory objects (Descriptors) implementation

Created     : 2003

Description : This file contains the implementation of the memory objects
              support.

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

//----------------------------------------------------------------------
// Descriptors Support
//----------------------------------------------------------------------

extend vr_ad_mem_obj {
   // Address of the object in the sparse memory
   !offset : vr_ad_addr_t;
   // Reference to the sparse memory
   !mem    : vr_ad_mem;
       attribute mem deep_copy = reference;

   // Size of the memory object
   !size   : vr_ad_addr_t;
   // Ignore this call
   private !ignore_call : bool;
   
   get_size() : int(bits:*) is {
      if size != 0 { return size };
      var l : list of byte = pack(packing.low, me);
      size = l.size();
      result = size;
   };
   
   get_lob_data() : list of byte is {
      result = pack(packing.low,me);
   };
   
   get_address(map : vr_ad_map) : vr_ad_addr_t is {
      assert_mem("get_address()");
      if map != NULL { 
         result = map.get_address_by_instance(mem)[0] + offset;
      } else {
         result = offset;
      };
   };
    
   get_direction(): vr_ad_rw_t is {
       result = mem.direction;
   };
             
   package update_body(addr : vr_ad_addr_t, data : list of byte, mask : 
    list of byte, parent : vr_ad_group, do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) is {
      if not ignore_call {
         var tmp_me := me;
         var lb : list of byte = pack(packing.low,me);
                       
          if mask is empty then {
              mask = mem.saved_mask.copy();
          };
         
          if mask is empty and lb is not empty then { 
              for i from addr to min(lb.size(), addr+data.size()).as_a(int)-1 {
                  lb[i] = data[i-addr];
              };
          } else if lb is not empty then {
              if mask.size() < data.size() then {
                  mask.resize(data.size(), TRUE, 0xff, TRUE);
              };
              
              for i from addr to min(lb.size(), addr+data.size()).as_a(int)-1 {
                  lb[i] = lb[i] & ~mask[i-addr] | data[i-addr] & mask[i-addr];
              };
          };
          if lb is not empty then { 
              unpack(packing.low,lb,tmp_me);
          } else {
              warning("VR_AD_FIX_MEM_UPDATE: The mem ", me, " object has no physical fields. Update not possible and skipped.");
          };
         
          if global.vr_ad_old_message() {
              vr_ad_message(LOW, append("Write to ", me, ", Address: ",
                                        hex(offset+addr),", data: ",hex(data)));
          } else {
              vr_ad_msg_info(LOW, "Write", me, 
                             append("Write to ", me, ", Address: ",
                                    hex(offset+addr),", data: ",hex(data)));
          };
      };
   };
   
   update_model() is {
      assert_mem("update_model()");
      ignore_call = TRUE;
      mem.update(offset,pack(packing.low,me),{});
      ignore_call = FALSE;
   };
   
   write_obj_val_backdoor() is {
      assert_mem("write_obj_val_backdoor()");
      mem.write_backdoor(offset, get_lob_data());
      update_model();
   };
   
   read_obj_val_backdoor() is {
      assert_mem("read_obj_val_backdoor()");
      var l : list of byte = mem.read_backdoor(offset, get_size());
      var temp_me := me;
      unpack(packing.low,l,temp_me);
   };
   
   package assert_mem(name : string) is {
      assert mem != NULL
      else error("You must allocate addresses for ", me,
       " before any call to ",name," For allocation use one of the methods ",
       "vr_ad_mem.alloc_obj() or vr_ad_mem.alloc_obj_rnd()");
   };
   
   has_width() : bool is {
      return FALSE;
   };
   
   get_width() : uint is{
      result = 1;
   };
};

struct vr_ad_mem_notify {
   mem_obj : vr_ad_mem_obj;
   address : vr_ad_addr_t;
   address_end : vr_ad_addr_t;
};
extend vr_ad_mem {
   !notify_list        : list of vr_ad_mem_notify;
   
   // This methods initializes mem_set if necessary.
   // The problem here was that memory can be create by:
   // A. Generate the memory
   // B. New memory with {.size == number};
   // C. New memory; mem.size == number
   // Since I want to init the set with the mem size, but I don't have
   // any hook where I know for sure that the size is set.
    package check_and_init_mem_set() is {
        if mem_set == NULL {
            mem_set = new;
            mem_set.set_size(VR_AD_ADDRESS_WIDTH);
            
            #ifndef VR_AD_USE_VR_SET {
            mem_set.set_policy(RANDOM);
            };
            #ifdef VR_AD_USE_VR_SET {
            mem_set.set_strategy(random);
            };
            mem_set.add_segment(0,size-1);
        }; 
   };
   
   //----------------------------------------------------------------------
   // Alloc and Dealloc methods:
   // 
   // 1. alloc_area()
   // 2. alloc_obj()
   // 3. alloc_from_set() :
   // 4. alloc_obj_from_set();
   // 5. alloc_obj_rnd()
   // 6. alloc_obj_rnd_from_set()
   // 7. dealloc_obj()
   // 8. dealloc_obj_to_set()
   // 9. dealloc_area()
   //----------------------------------------------------------------------
   // 1. alloc_area()
    // alloc the area (set) [min_addr..max_addr]
   alloc_area(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) : vr_ad_set is {
      check_and_init_mem_set();
      result = mem_set.alloc(max_addr-min_addr, max_addr-min_addr, min_addr, max_addr, 1);
      if result != NULL {
         message(VR_AD_ALLOC,LOW,"Alloc area [",result.get_address(),"..",
          result.get_address()+result.get_size() - 1, "] from: ",me,".mem_set");
      } else {
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc area"), " [",
          min_addr,"..",max_addr,"] from: ",me,".mem_set");
      };
   };
   
   // 2. alloc_obj()
   alloc_obj(addr : vr_ad_addr_t, mem_obj : vr_ad_mem_obj) : bool is {
      check_and_init_mem_set();
      // object size in addresses
      var obj_size : uint = 
        div_round_up(mem_obj.get_size(), addressing_width_in_bytes);
      
      var l:= 
        mem_set.random_span_general(obj_size-1, obj_size-1, 
         addr,addr+obj_size-1 , 1);
      if l is not empty {
         attach_to_address(l[0],l[1],mem_obj);
         result = TRUE;
         message(VR_AD_ALLOC,LOW,"Alloc object ",mem_obj," [",l[0],"..",l[1], "] from: ",me,".mem_set");
      } else {
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc object"), " ",mem_obj," [",addr,"..",addr+obj_size-1,
          "] from: ",me,".mem_set");
         result = FALSE;
         
      };
   };
   
   // 3. alloc_space_using_set()
   alloc_from_set(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    set : vr_ad_set) : vr_ad_set is {
      result = set.alloc(max_addr-min_addr-1, max_addr-min_addr-1, min_addr, max_addr, 1);
      if result != NULL {
         message(VR_AD_ALLOC,LOW,"Alloc area [",min_addr,"..",max_addr, "] from: ",set);
      } else {
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc area"), " [",min_addr,"..",max_addr,"] from: ",set);
      };
   };
   
   // 4. alloc_obj_rnd_using_set()
   alloc_obj_from_set(addr : vr_ad_addr_t, mem_obj : vr_ad_mem_obj, 
    set : vr_ad_set) : bool is {
      var obj_size : uint = 
      div_round_up(mem_obj.get_size(), addressing_width_in_bytes);
      var tmp_set : vr_ad_set = 
        set.alloc(obj_size-1, obj_size-1, addr, addr+obj_size-1, 1);   
      if tmp_set != NULL {
         result = TRUE;
         attach_to_address(addr,addr+obj_size-1,mem_obj);
         message(VR_AD_ALLOC,LOW,"Alloc object ",mem_obj," [",tmp_set.get_address(),"..",
          tmp_set.get_address() + tmp_set.get_size() -1 , "] from: ",set);
      } else {
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc object"), " ",mem_obj," [",addr,"..",addr+obj_size-1," from: ",set);
      };
   };

   // 5. alloc_obj_rnd()
   alloc_obj_rnd(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t,
    mem_obj : vr_ad_mem_obj, alignment : vr_ad_addr_t) : vr_ad_addr_t is {
      check_and_init_mem_set();

      var obj_size : uint = 
        div_round_up(mem_obj.get_size(), addressing_width_in_bytes);
      var l:= 
        mem_set.random_span_general(obj_size-1, obj_size-1, 
         min_addr,max_addr , alignment);
      if l is not empty {
         result = l[0];
         attach_to_address(l[0],l[1],mem_obj);
         message(VR_AD_ALLOC,LOW,"Alloc object (rnd) ",mem_obj," [",l[0],"..",l[1], 
          "] from: ",me,".mem_set");
      } else {
         result = UNDEF;
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc object (rnd)")," ",mem_obj," from: ",me,".mem_set");
      };
   };
   
   // 6. alloc_obj_using_set()
   alloc_obj_rnd_from_set(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    mem_obj : vr_ad_mem_obj, set : vr_ad_set, alignment : vr_ad_addr_t) : 
     vr_ad_addr_t is {
      var obj_size : uint = 
      div_round_up(mem_obj.get_size(), addressing_width_in_bytes);
      var tmp_set : vr_ad_set = 
        set.alloc(obj_size-1, obj_size-1, min_addr, max_addr, alignment);
      
      if tmp_set != NULL {
         result = tmp_set.get_address();
         attach_to_address(result,result+tmp_set.get_size()-1, mem_obj);
         message(VR_AD_ALLOC,LOW,"Alloc object (rnd) ",mem_obj," [",tmp_set.get_address(),"..",
          tmp_set.get_address() + tmp_set.get_size() -1,"] from  ",set);
      } else {
         message(VR_AD_ALLOC,LOW,vt.text_style(LIGHT_RED,
          "Failed to alloc object (rnd)"), " ",mem_obj," from set: ",set);
         result = UNDEF;
      };
   };
   
   // 7. dealloc_obj()
   dealloc_obj(mem_obj : vr_ad_mem_obj) is {
      check_and_init_mem_set();
      var nidx : int = notify_list.first_index(it.mem_obj == mem_obj);
      assert nidx != UNDEF
        else error("Cannot deallocate before allocation");
      mem_set.add_segment(notify_list[nidx].address,notify_list[nidx].address_end);
      message(VR_AD_ALLOC,LOW,"Dealloc object ",mem_obj," [",notify_list[nidx].address,"..",
         notify_list[nidx].address_end, "] to  ",me,".mem_set");
      notify_list.delete(nidx); 
      mem_obj.mem = NULL;
   };
   
   // 8. dealloc_obj_using_set()
   dealloc_obj_to_set(mem_obj : vr_ad_mem_obj, set : vr_ad_set) is {
      var nidx : int = notify_list.first_index(it.mem_obj == mem_obj);
      assert nidx != UNDEF
        else error("Cannot deallocate before allocation");
      set.add_segment(notify_list[nidx].address,notify_list[nidx].address_end);
      message(VR_AD_ALLOC,LOW,"Dealloc object ",mem_obj," [",notify_list[nidx].address,"..",
        notify_list[nidx].address_end, "[ to  ",set);
      notify_list.delete(nidx);
      mem_obj.mem = NULL;
   };
   
   // Dealloc area
   dealloc_area(min_addr: vr_ad_addr_t, max_addr : vr_ad_addr_t) is {
      check_and_init_mem_set();
      mem_set.add_segment(min_addr, max_addr);
      message(VR_AD_ALLOC,LOW,"Dealloc area [",min_addr,"..",max_addr,
       "] to  ",me,".mem_set");
   };
   
   // Get memory objects list
   get_obj_list() : list of vr_ad_mem_obj is {
      for each (n) in notify_list {
         result.add(n.mem_obj);
      };
   }; 
   
   // attach_to_address()
   package attach_to_address(addr : vr_ad_addr_t, addr_end : vr_ad_addr_t, 
    mem_obj : vr_ad_mem_obj) is {
      var n : vr_ad_mem_notify = new;
      n.mem_obj = mem_obj;
      n.address = addr;
      n.address_end = addr_end;
      notify_list.add(n);
      // Update the object offset
      mem_obj.offset = addr;
      mem_obj.mem = me;
   };
   
   
   get_mem_obj_by_address(addr : vr_ad_addr_t) : vr_ad_mem_obj is {
      for each (s) in notify_list {
         if s.address <= addr and s.address_end >= addr {
            return s.mem_obj;
         };
      };
   };
   
   package post_access_internal(direction : vr_ad_rw_t) is only {
      emit access;
      post_access(direction);
      if direction == WRITE {
         for each (s) in notify_list {
            // Written data:    A |------------------|B
            // Memory obj:   a|----------------|b
            var A : vr_ad_addr_t = last_written_addr;
            var B : vr_ad_addr_t = last_written_addr + (
            	div_round_up(last_written_data.size(),addressing_width_in_bytes)) - 1;
            var a : vr_ad_addr_t = s.address;
            var b : vr_ad_addr_t = s.address_end;
            if A <= b and B >= a {
               var addr : vr_ad_addr_t = A < a ? 0 : A - a;
               var min_idx : uint = (A < a ? a - A : 0) * addressing_width_in_bytes;
               var max_idx : uint = ((B > b ? b - A : B - A)+1) * addressing_width_in_bytes-1;
               max_idx = min(max_idx,last_written_data.size()-1);
               s.mem_obj.update_wrap(addr,last_written_data[min_idx..max_idx],{}, 
                access_path, TRUE, TRUE,NULL);
            };
         };
      };
   };
    
    !saved_mask : list of byte; 
    
    update(addr : vr_ad_addr_t, data : list of byte, mask : list of byte) is first {
        saved_mask = mask.copy();
    };
    update(addr : vr_ad_addr_t, data : list of byte, mask : list of byte) is also {
        saved_mask.clear();
    }; 
    
};

extend vr_ad_map {
   alloc_obj(addr : vr_ad_addr_t, mem_obj : vr_ad_mem_obj) : bool is {
      var cur_node : vr_ad_node = get_node_by_address_r(addr);
      if cur_node.ad_item is a vr_ad_mem (mem) {
         return mem.alloc_obj(addr-cur_node.offset, mem_obj);
      } else {
         error("Address: ",addr," is not a RAM. Cannot allocate space from it");
      };
   };
};
};

//----------------------------------------------------------------------
// vr_ad_mem Macros
//----------------------------------------------------------------------
//----------------------------------------------------------------------
// define reg new macro:
// A. Define a reg type + instantiate it in a register-file:
//               <NAME>     <REG_FILE> <OFFSET>
//    reg_def EX_TX_DATA XCORE      0x10    { 
//         <NAME>   <TYPE>            <MASK> <RESET VALUE>
//        +%status  : bool           : R   : 0x0;
//         %data    : uint(bits:31)  : RW  : 0x0;
//    };
// B. Define only a register type:
//               <NAME> 
//    reg_def EX_RX_DATA    { 
//         <NAME>   <TYPE>            <MASK> <RESET VALUE>
//        +%status  : bool           : R   : 0x0;
//         %data    : uint(bits:31)  : RW  : 0x0;
//    };
//----------------------------------------------------------------------
extend global {
   // Adds field coverage
   // Supprt for cov, cov_r, cov_w, cov_rw
   vr_ad_mem_fld_cov(mem_kind : string, mem_field : string, f_name : string, f_type : string, cover_t : string) : list of string is {
       case cover_t {
           "cov" : {
               result.add(append("    cover obj_access(obj_kind == ",mem_kind,") is also {"));
               result.add(append("        item ",mem_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe();"));
               result.add("    };");
           };
           "cov_rw" : {
               result.add(append("    cover obj_access(obj_kind == ",mem_kind,") is also {"));
               result.add(append("        item ",mem_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",mem_field,"_",f_name,", direction;"));
               result.add("    };");
           };
           "cov_r" : {
               result.add(append("    cover obj_access(obj_kind == ",mem_kind,") is also {"));
               result.add(append("        item ",mem_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",mem_field,"_",f_name,", direction using ignore = direction == WRITE;"));
               result.add("    };");
           };
           "cov_w" : {
               result.add(append("    cover obj_access(obj_kind == ",mem_kind,") is also {"));
               result.add(append("        item ",mem_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",mem_field,"_",f_name,", direction using ignore = direction == READ;"));
               result.add("    };");
           };
           default : {
               //error("Unknown cover type: ", cover_t);
               error("Unknown cover type: ", cover_t, ", defined for field '", f_name, "' of mem kind '", mem_kind,"'.");
           };
       };
   }; 
};
define <vr_ad_mem_def_imp'statement> "mem_obj_def <mem_name'name> <b'block>" as computed {
   var los : list of string;
   los.add(append("{extend vr_ad_mem_obj_kind :  [",<1>,"];"));
      los.add(append("extend ",<1>," vr_ad_mem_obj {"));
         
      var fields : list of string;
      var blk : string;
      blk = str_expand_dots(<2>);
      if blk ~ "/^\s*{(.*)}\s*$/" {
         blk = $1;
      };
      // Must split according to "{" and "}" because user can use
      // "when XXX reg { reg_def ..."
      blk = str_replace(blk,";","^^^^");
      blk = str_replace(blk,"{","{^^^^");
      blk = str_replace(blk,"}","^^^^}");
      fields = str_split(blk,"^^^^");
      var mem_field : string = str_lower(<1>);
         
      for each (f) in fields {
         if f ~ "/^\s*mem_fld\s*([!%]*)([][a-zA-Z0-9_]*)\s*:\s*([[a-zA-Z].*)/" {
            var f_cover    : bool;
            var f_cover_t  : string; 
            var f_name     : string = $2;
            var f_type     : string;
            var remain_fld : string = $3;
            var remain : list of string = str_split(remain_fld, ":");
            var f_no_gen : string = ($1 ~ "/!/" ? "!" : "");
            
            // Have the following cases:
            // 1. field : byte | uint | bit | bool ...
            // 2. field : uint(bits:<num>)
            // 3. field : byte | uint | bit | bool : <MASK> : <RESET_VAL>
            // 4. field : uint(bits:<num>)         : <MASK> : <RESET_VAL> 
            // Since I splited by ":", I want to return "bits" + ":" + <num> 
            // to one word
            if remain[0] ~ "/\(/" {
               remain[1] = append(remain[0],":",remain[1]);
               compute remain.pop0();
            };
            f_type = remain.pop0();
            for each (attr) in remain {
               remain[index] = str_replace(attr,"/\s/","");
            };
            // I check that the "cov" is in the right place:
            // 1. field : type : cov
            // 2. field : type : mask : reset [: future extensions] : cov
            // One corner case can be:
            // 3. field : type : mask : cov (cov is an enum of reset value)
            // conclusion: "cov" can not be located in 3rd place
            if remain.last(TRUE) ~ "/^cov/" and remain.size() != 2 {
                f_cover =  TRUE;
                f_cover_t = remain.pop();
            };
            los.add(append("    %",f_no_gen, f_name," : ",f_type,";"));
            // Remove list size from the field name:
            // fname[4] : list of byte
            // Note that I do that only AFTER the f_name is written for a field
            f_name = str_replace(f_name,"/\[.*\]/","");
            if f_cover {
               los.add(vr_ad_mem_fld_cov(<1>,mem_field,f_name,f_type,f_cover_t));
            };
         } else {
            los.add(append("    ",f,"; "));
         };
      };
         
      los.add("};");
      los.add("}");
   #ifndef STANDARD_E {
      if vr_ad_manager.create_file_from_def_reg {
         var f : file;
         f =  files.open("mem_temp.e","a","text file");
         files.write(f,"<'");
         for each (l) in los {
            files.write(f,l);
         };
         files.write(f,"'>"); --<'
         files.close(f);
      };
   };
   return str_join(los," ");
};

//----------------------------------------------------------------------
// Memmory access macros:
//----------------------------------------------------------------------
#ifndef STANDARD_E {
define <vr_ad_write_mem_obj'action> "[vr_ad_]write_mem_obj[ect] <obj'exp>[ <mask'exp>]" as {
   var cur_addr : vr_ad_addr_t;
   if <obj'exp> is a vr_ad_mem_obj (mo) {
      assert mo.mem != NULL;
      cur_addr = driver.addr_map.get_address_by_instance(mo.mem)[0] + mo.offset;
      do_write_mem(cur_addr, pack(packing.low,<obj'exp>), 
    pack(packing.low,<mask'exp|0x0>), source_location());
   } else {
      error("Macro parameter must be a vr_ad_mem_obj");
   };
};
   
define <vr_ad_write_mem_obj_op'action> "[vr_ad_]write_mem_obj[ect] <gen_op'block> <obj'exp>[ <mask'exp>]" as {
   var cur_addr : vr_ad_addr_t;
   if <obj'exp> is a vr_ad_mem_obj (mo) {
      assert mo.mem != NULL;
      do mem_op keeping {
         .direction == WRITE;
         .source_location == source_location();
         .address == driver.addr_map.get_address_by_instance(mo.mem)[0] + mo.offset;
         .data == pack(packing.low,<obj'exp>);
         for it <gen_op'block>;
      };
   } else {
      error("Macro parameter must be a vr_ad_mem_obj");
   };
};

//----------------------------------------
// Read memory object with op constraints
//    read_mem_obj {.backdoor} 0x1000;
//----------------------------------------
define <vr_ad_read_mem_obj'action> "[vr_ad_]read_mem_obj[ect] <obj'exp>" as {
   var cur_addr : vr_ad_addr_t;
   if <obj'exp> == NULL { <obj'exp> = new };
   if <obj'exp> is a vr_ad_mem_obj (mo) {
      assert mo.mem != NULL;
      cur_addr = driver.addr_map.get_address_by_instance(mo.mem)[0] + mo.offset;
      var l : list of byte = do_read_mem(cur_addr, mo.get_size(), source_location());
      unpack(packing.low,l,<obj'exp>);
   } else {
      error("Macro parameter must be a vr_ad_mem_obj");
   };
};
   
define <vr_ad_read_mem_obj_op'action> "[vr_ad_]read_mem_obj[ect] <gen_op'block> <obj'exp>" as {
   var cur_addr : vr_ad_addr_t;
   if <obj'exp> is a vr_ad_mem_obj (mo) {
      assert mo.mem != NULL;
      do mem_op keeping {
         .direction == READ;
         .source_location == source_location();
         .address == driver.addr_map.get_address_by_instance(mo.mem)[0] + mo.offset;
         .num_of_bytes == mo.get_size();
         for it <gen_op'block>;
      };
      unpack(packing.low,mem_op.data,<obj'exp>);
   } else {
      error("Macro parameter must be a vr_ad_mem_obj");
   };
};

} #else {
   
   define <vr_ad_read_mem_obj_op'action> "[vr_ad_]read_mem_obj[ect] <gen_op'block> <obj'exp>" as {
      {}; 
   };
   define <vr_ad_write_mem_obj_op'action> "[vr_ad_]write_mem_obj[ect] <gen_op'block> <obj'exp>[ <mask'exp>]" as {
      {}; 
   };
   define <vr_ad_read_mem_obj'action> "[vr_ad_]read_mem_obj[ect] <obj'exp>" as {
      {}; 
   };
   define <vr_ad_write_mem_obj'action> "[vr_ad_]write_mem_obj[ect] <obj'exp>[ <mask'exp>]" as {
      {};
   };
};
   
'>
