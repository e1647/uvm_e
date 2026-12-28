## UVC MSI mode checksum: 2091058804
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_imp.e

Title       : Register model - Register implementation 

Created     : 2003

Description : This file contains the implementation of the register model

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2013 Cadence Design Systems, Inc.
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

// Used by possible update mechanism
struct vr_ad_possible_value {
   bus_val : vr_ad_data_t;
   val     : vr_ad_data_t;
};

extend vr_ad_reg_static_info {
   !fields_info : list of vr_ad_reg_field_info;
   // performance improvement, move from vr_ad_reg_field_info to here
   // and will clean this list at the end
   !fld_reset_val_list : list of vr_ad_data_t;
   // Turns messages on and off
   !msg_on_off : bool;  
   // Update on compare
   !do_update_on_compare : bool;
   // Possible values
   !possible_values : list of vr_ad_possible_value;
   // Reset sticky bits
   !reset_sticky_bits : vr_ad_data_t;
   
   init() is also {
      do_update_on_compare = TRUE;
      msg_on_off = TRUE;
   };
};

#ifndef STANDARD_E {
extend vr_ad_manager {
    call_post_access   : bool;
    ignore_write_mask : bool;
    
    init() is also {
        call_post_access = TRUE;
        ignore_write_mask = FALSE;
    };
};

extend vr_ad_reg_base {                          
   gen_static_info() is undefined;
       
   create_fields_info() is {
      assert static_info != NULL;
      var rf_st : rf_struct = rf_manager.get_exact_subtype_of_instance(me);
      var bi : int; 
      var reg_field : vr_ad_reg_field_info;
      
      for each (f) in rf_st.get_fields() {
         if f.is_physical() {
            reg_field = new vr_ad_reg_field_info with {
                .reg = me;
                .prev_fld_mask = NONE;
            };
            static_info.fields_info.add(reg_field);
            reg_field.fld_name = f.get_name();
            reg_field.fld_type = f.get_type();
            reg_field.fld_size = 
              global.vr_ad_manager.get_size_of_field(me,f,0);
            if reg_field.fld_size == 0 {
               message(NONE, 
                       "Warning: Register field is empty.\n",
                       "Field ",reg_field.fld_name," of register ",
                       me," has 0 size. If the field is a struct, make sure the ",
                       " struct has physical fields. ",
                       "If the field is a list, make sure the list is not empty."); 
            };
            static_info.size_in_bits += reg_field.fld_size;
         };
      };
      
      assert static_info.size_in_bits <= VR_AD_DATA_WIDTH
           else error("Data width too small.\n",
            "VR_AD_DATA_WIDTH is defined as: ",VR_AD_DATA_WIDTH,
            " but the size of ",me," is: ",static_info.size_in_bits,
            ". You must define ",
            "VR_AD_DATA_WIDTH to be at least the same as the maximum ",
            "register size.\nSee \"Defining the Register Address and Data ",
            "Width\" in the Registers and Memory documentation.");
      static_info.size = div_round_up(static_info.size_in_bits,8);
      
      bi = packing_mode == packing.high ? static_info.size_in_bits : 0;
      for each (f) in static_info.fields_info {
         if packing_mode == packing.high {
            f.fld_fidx = bi - f.fld_size;
            bi -= f.fld_size;
         } else {
            f.fld_fidx = bi;
            bi += f.fld_size;
         };
      };
      static_info.fld_reset_val_list.resize(static_info.fields_info.size());
   };
   
    calc_attributes() is {
      calc_reg_attributes();
   };
   
   create_static_info(p_ad_item : vr_ad_base) is {
      gen_static_info();
      #ifdef VR_AD_ON_SETUP_STATIC_INFO { 
          if not static_info.p_ad.has(it == p_ad_item) {
              static_info.p_ad.add(p_ad_item);
          };
      };
      static_info.wmask = ~0;
      static_info.rmask = ~0;
      static_info.compare_mask = ~0;
      static_info.msg_str = me.to_string();
      create_fields_info();
     
       // For "not filling the stack" - this method defined under each subtype
       //update_attributes();         // R, RW
      
       var my_type := rf_manager.get_exact_subtype_of_instance(me);
       var rf_method_update :=
         rf_manager.get_exact_subtype_of_instance(me).get_method(append(kind, "_update_attributes"));
       if rf_method_update != NULL {
           compute(rf_method_update.invoke_unsafe(me, {TRUE.unsafe(); "".unsafe()}));
       };
            
      calc_attributes();           // reg_size
      static_info.rmask_default_data = static_info.reset_value;
      set_static_info();           // hdl_path, mask hook
      set_backdoor_auto_update(backdoor_auto_update);
      if static_info.backdoor_path != "" {
         set_backdoor_path(static_info.backdoor_path);
      };
   };
   
   get_kind_string() : string is {
      result = kind.as_a(string);
   };
   
   // Returns register description
   get_description() : string is {
       create_static_info_if_needed();
       result = static_info.description;
      if result == "" {
         result = "No Description";
      };
   };
   
   
   // Calculate register 
   calc_reg_attributes() is {
     
      for each (f) in get_fields_info() {
         if f.attr_updated and f.fld_size != 0 { 
            case f.fld_mask {
               [R,RS] : {
                  static_info.wmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
               }; 
               [RW1C,RW1CS] : { 
                  static_info.w1c_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
               };
               [RW1S,RW1SS] : {
                  static_info.w1s_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
               };

               [W,WS,Wo] : {
                  static_info.rmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
               };
               [RC,RCS] : {
                  static_info.rcmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
               };
               [W1T]   : {
                  static_info.tglmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
               };
            };
             #ifdef VR_AD_ON_SETUP_STATIC_INFO { 
                 static_info.reset_value[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 
                   static_info.fld_reset_val_list[index];
             };
            // Update sticky bits
            if f.fld_mask in [RWS, RS, RW1CS, WS, RCS, RW1SS] {
               static_info.reset_sticky_bits[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
            };
         };
      };
      static_info.fld_reset_val_list.clear();
   };
   
   // internal method for generate static information  
   update_reg_attributes(reset_val : vr_ad_data_t, wmask : vr_ad_data_t) is {
      static_info.reset_value = reset_val;
      static_info.wmask = wmask;
   };
   
   update_field_attributes(name : string, attrbs : list of string) is {
      var field_idx := static_info.fields_info.first_index(.fld_name == name);
      
       if field_idx == UNDEF {
           // seems that this field was defined in another subtype of this struct
           return;
       };
       //assert field_idx != UNDEF
        //else error("Unknown field. \n",
         //"Field ",name," does not exist in ",me); 
       
      var field_i := static_info.fields_info[field_idx];
      assert attrbs.size() == 2
        else error("Wrong number of field attributes.\n",
         "Field ",name," in ",me," was defined with wrong number of ",
         "attributes: ",str_join(attrbs,", "));
      field_i.attr_updated  = TRUE;
      var fmask :=  attrbs[0].as_a(vr_ad_field_attribute_t);
      field_i.initial_fld_mask = fmask;
      field_i.fld_mask = fmask;
      if field_i.fld_type is a rf_enum (enm) {
         // Extract the enum value from the string I got
         var temp_val := enm.get_item_by_name(attrbs[1]);
         assert temp_val != NULL else
           error("Wrong reset value.\n",
            attrbs[1]," is not a legal reset value for the field - \"",name,"\" in register ",me);
         static_info.fld_reset_val_list[field_idx] = temp_val.get_value();
      } else if field_i.fld_type is a rf_bool {
         assert attrbs[1] == "TRUE" or attrbs[1] == "FALSE" else
         error("Wrong reset value.\n",
          attrbs[1]," is not a legal reset value for the field - \"",name,
          "\" in register ",me);
         static_info.fld_reset_val_list[field_idx] = attrbs[1].as_a(bool).as_a(vr_ad_data_t);
      } else {
         static_info.fld_reset_val_list[field_idx] = attrbs[1].as_a(vr_ad_data_int);
      };
   };
   
   // Change field attribute
   change_fld_attribute(fld_name : string, new_attr : vr_ad_field_attribute_t) is {
       create_static_info_if_needed();
      var f : vr_ad_reg_field_info = 
        static_info.fields_info.first(.fld_name == fld_name);
      
       if f == NULL {
           // seems that this field was defined in another suntype
           return;
       };
       //assert f != NULL 
        //else error("Field ",fld_name, " does not exist in ", me);
      
       // Reset previous attribute
       f.prev_fld_mask = f.fld_mask;
       case f.fld_mask {
          [R,RS] : {
             static_info.wmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          }; 
          [RW1C,RW1CS] : { 
             static_info.w1c_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          };
          [RW1S,RW1SS] : {
             static_info.w1s_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          };
          [W,WS] : {
             static_info.rmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          };
          [RC,RCS] : {
             static_info.rcmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          };
          [W1T]   : {
             static_info.tglmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          };
       };
       // Change new attribute
       case new_attr {
          [R,RS] : {
             static_info.wmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          }; 
          [RW1C,RW1CS] : { 
             static_info.w1c_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          };
          [RW1S, RW1SS] : {
             static_info.w1s_mask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          };
          [W,WS] : {
             static_info.rmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
          };
          [RC,RCS] : {
             static_info.rcmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          };
          [W1T]   : {
             static_info.tglmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
          };
       };
      
       if new_attr in [RWS, RS, RW1CS, WS, RCS, RW1SS] {
          static_info.reset_sticky_bits[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
       } else {
          static_info.reset_sticky_bits[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 0;
       };
      
      f.fld_mask = new_attr;
   };
   
   // get the register size
   get_size() : int(bits:*) is {
      if static_info != NULL and static_info.size != 0 {
         result = static_info.size;
      } else {
         result = global.vr_ad_manager.get_size_in_bits(me);
         assert result != 0
           else error("Register with no physical fields. ",me);
         
         result = div_round_up(result,8);
      };
   };

   // get the register size in bits
   get_size_in_bits() : uint is {
      if static_info != NULL and static_info.size != 0 {
         result = static_info.size_in_bits;
      } else {
         result = global.vr_ad_manager.get_size_in_bits(me);
         assert result != 0
           else error("Register with no physical fields. ",me);
         
         assert result <= VR_AD_DATA_WIDTH
             else error("Data width too small.\n",
            "VR_AD_DATA_WIDTH is defined as: ",VR_AD_DATA_WIDTH,
            " but the size of ",me," is: ",result,". You must define ",
            "VR_AD_DATA_WIDTH to be at least the same as the maximum ",
            "register size.\nSee \"Defining the Register Address and Data ",
            "Width\" in the Registers and Memory documentation.");
      };
   };
   
   get_packing_option() : pack_options is {
      result = packing_mode;
      if result == NULL {
         result = packing.high;
      };
   };
   
   // read a register
   package fetch_body(addr : vr_ad_addr_t, size : uint, 
    parent : vr_ad_group,  do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) : list of byte is {
      var addr_width_in_bytes : uint;
      assert parent != NULL or addr == 0;
      addr_width_in_bytes = parent == NULL ? 1 : parent.get_addr_width_in_bytes();
      var min_byte : uint = addr*addr_width_in_bytes;
      var max_byte : uint = min(min_byte+size,get_size());
      
      if in_op { 
          var tvalue   : vr_ad_data_t = read_reg_rawval();
          return %{tvalue}[min_byte..max_byte-1];
      }; 
       
      var tvalue   : vr_ad_data_t;
      var rcmask   : vr_ad_data_t;
      
      if node_info != NULL {
         rcmask = node_info.rcmask;
      } else {
         rcmask = static_info.rcmask;
      };

      assert min_byte < max_byte
        else error("Address too large.\n",
         "Address must be smaller than the register size. Cannot fetch addr ",
         addr," of register ", me);
      tvalue = get_masked_reg_val(node_info);
           
      result = %{tvalue}[min_byte..max_byte-1];
      set_static_info_direction(READ);
      set_static_info_parent(parent);
       
       if  _called_by_compare {
           // no need to update the register
           return result;
       };
       
      if do_side_effect {
          if not _called_by_compare {
              emit access;
          };
      };
      update_static_info(tvalue, UNDEF, READ, {});
      
      if print_msgs {
          if global.vr_ad_old_message() {
              vr_ad_message(LOW, get_msg(FETCH));
          } else {
              print_msg(FETCH);
          };
      };
      // Clear the register if needed
       if rcmask != 0 {
           write_reg_val(tvalue & ~rcmask);
       };
       if do_side_effect {
           // the event is emitted after register value is updated,
           // including mask effects
           if me is a vr_ad_reg (r)  {
             if not _called_by_compare {
                 emit r.reg_updated;
             };
           };
       };
   };
   
    // write a register - body
    package update_body(addr: vr_ad_addr_t,data :  list of byte, 
    user_mask : list of byte,  parent : vr_ad_group, do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) is only {
      // This limitation is because I don't know which byte is address 1
      // It can be the 2nd byte in address width 1 or
      // the 3th byte in address width 2 ...
      assert parent != NULL or addr == 0;

      var tmp_me := me;
      var addr_width_in_bytes : uint;
      var ndata       :   vr_ad_data_t;  // data in numeric form
      var read_data   :   vr_ad_data_t = read_reg_rawval();
       
      addr_width_in_bytes = parent == NULL ? 1 : parent.get_addr_width_in_bytes();
      ndata = pack(packing.low,data) << addr*addr_width_in_bytes*8;
      // Upon an update - remove possible updates of this data
      remove_possible_value(ndata);
      
      var temp_pack := get_packing_option();
      // Write coverage need to be sample without considering the mask
      var temp_val := ndata[0..get_size_in_bits() - 1];
        // Write to the register the data we got (from the user), ndata
      unpack(temp_pack, temp_val, tmp_me);
      set_static_info_direction(WRITE);
      set_static_info_parent(parent);
      if do_side_effect {
          emit access;
      };
        
      ndata = get_masked_data(addr,ndata,data,read_data,user_mask,
                              addr_width_in_bytes,node_info);
       
        // Unpack the data into me.
        var temp_val1 := ndata[0..get_size_in_bits() - 1];
        
        if temp_val != temp_val1 {
            // temp_val1 is the data of me, after applying mask
            unpack(temp_pack, temp_val1, tmp_me);
        };
        
        update_static_info(ndata, read_data, WRITE, data);
        if do_side_effect {
            if me is a vr_ad_reg (r) {
                // the event is emitted after register value is updated,
                // including mask effects
                emit r.reg_updated;
            };
        };
        if print_msgs {
            if global.vr_ad_old_message() {
                vr_ad_message(LOW, get_msg(UPDATE));
            } else {
                print_msg(UPDATE);
            };
        };
    };
    
    
   //Internal method: used to compute the data according to the register masks.
   //The method behavior/signature might change in the future
    get_masked_data(addr: vr_ad_addr_t,
                    ndata:vr_ad_data_t,
                    data:list of byte,
                    read_data : vr_ad_data_t,
                    user_mask : list of byte,
                    addr_width_in_bytes : uint,--relevant only for non empty user mask
                    node_info : vr_ad_node_static_info):vr_ad_data_t is {
      var size_mask   :   vr_ad_data_t;  // needed when data < register size
      var cur_mask    :   vr_ad_data_t = ~0;  // total mask
      var umask       :   vr_ad_data_t;  // user mask
      
      umask = user_mask.is_empty() ? ~0 : 
        (pack(packing.low,user_mask) << addr*addr_width_in_bytes*8);
      cur_mask = umask;-- & wmask;
      if data.size() < get_size() {
         var temp_mask : vr_ad_data_t = ~0;
         size_mask = 
           (temp_mask[min(get_size_in_bits(),data.size()*8)-1:0])<<
           addr*addr_width_in_bytes*8;
         cur_mask &= size_mask; 
      };
        
      ndata = get_user_data(ndata,read_data);  
      result = apply_write_mask(cur_mask,read_data,ndata,node_info);
   };
    
   //Internal method: takes a new write data and converts it according
   //to the register write policies 
   apply_write_mask(cur_mask:vr_ad_data_t,
                    read_data:vr_ad_data_t,
                    ndata:vr_ad_data_t,
                    node_info:vr_ad_node_static_info):vr_ad_data_t is {
       
       if use_global_masks(node_info) {
           var wmask       :   vr_ad_data_t;  // write mask
           var w1c_mask    :   vr_ad_data_t;
           var w1s_mask    :   vr_ad_data_t;
           
           if node_info != NULL {
               wmask = node_info.wmask;
               w1c_mask = node_info.w1c_mask;
               w1s_mask = node_info.w1s_mask;
           } else {
               wmask = get_wmask();--static_info.wmask;
               w1c_mask = get_w1c_mask();
               w1s_mask = static_info.w1s_mask;
           };          
        
           cur_mask = cur_mask & wmask;  
                   
           if w1c_mask != 0 {
               cur_mask = cur_mask & ~(~ndata & w1c_mask);
               ndata    = ndata & ~w1c_mask;
           };
           if w1s_mask != 0 {
               cur_mask = cur_mask & ~(~ndata & w1s_mask);
           };
      
           var tglmask := get_tglmask();
           if tglmask != 0 {
               ndata = ((ndata ^ read_data) & tglmask) |
                 (ndata & ~tglmask);
           };
       } else {
           for each (f) in get_fields_info() {
               if vr_ad_manager.ignore_write_mask {
                   ndata[f.fld_fidx+f.fld_size-1:f.fld_fidx] =
                     ndata[f.fld_fidx+f.fld_size-1:f.fld_fidx];
               } else {
                   ndata[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 
                     f.get_field_write_data_according_to_policy(
                         read_data[f.fld_fidx+f.fld_size-1:f.fld_fidx],
                         ndata[f.fld_fidx+f.fld_size-1:f.fld_fidx]);
               };
           };
       };
        
       ndata = (read_data & ~cur_mask) | (ndata & cur_mask);  
       result = ndata;       
   }; 
    
   //checks whether the masks fields of the static info have been changed
   //not through the change_fld_attribute api or that an overriding mask
   //is being used (through the node_info parameter)
   use_global_masks(node_info:vr_ad_node_static_info):bool is {        
       if node_info != NULL {
           return TRUE;
       };
       
       //for backward compability - for previous access policies we continue
       //with the previous implementation, including the register mask
       //fields
       result = uses_only_old_masks();
   };
        
   get_user_data(ndata : vr_ad_data_t, prev_data : vr_ad_data_t) : vr_ad_data_t is {
      return ndata;
   };
   
   package pre_access_internal(direction : vr_ad_rw_t) is only {
      pre_access(direction);
      
      //fields pre access
      //called after the reg's pre_access similarly to pre_generate()
      for each (f) in get_fields_info() {
          f.pre_access(direction);
      }; 
       
      if direction == READ {
         notify(direction);
      };
   };
   
   package post_access_internal(direction : vr_ad_rw_t) is only { 
      // notify() should be called before post_access() 
      // ( Take for example Write-Only registers that notifies other 
      // registers and cleares )
       if direction == WRITE {
           notify(direction); 
       };
       
       //fields post access
       //called before the reg's post_access similarly to post_generate()
       for each (f) in get_fields_info() {
           f.post_access(direction);
       };
       if global.vr_ad_manager.call_post_access {
           post_access(direction);
       };
       // and back to default 
       global.vr_ad_manager.call_post_access = TRUE;
       
       var reg_value : vr_ad_data_t = read_reg_rawval();
       if reg_value != static_info.cur_value {
           update_static_info(reg_value, static_info.cur_value, 
                              direction, {});
       };
   };
   
   // This method must be called from inside update(), fetch() or compare_and_update
   get_abs_addr_string(parent : vr_ad_group) : string is {
      if parent != NULL {
          result = hex("Addr ",
                       get_access_path().sum(.get_access_node_offset()),": ");
      };
   };
   
   get_err_msg(ref_data : vr_ad_data_t, read_data : vr_ad_data_t, 
    compare_mask : vr_ad_data_t) : string is  {
      var addr_string : string = get_abs_addr_string(get_access_parent());
      var reg_file_string : string = 
        get_access_parent() == NULL ? "" : append(" in ", get_access_parent());
      // Find the register fields that has a mismach
      var bus_reg := new vr_ad_reg with {
         .kind = kind;
         .packing_mode = packing_mode;

      };
      bus_reg.write_reg_rawval(read_data & compare_mask);
      
      // Can not do a diff with 'me' because there is a compare mask
      var ref_reg := new vr_ad_reg with {
         .kind = kind;
         .packing_mode = packing_mode;
      };
      ref_reg.write_reg_rawval(ref_data & compare_mask);
      
      // find the diff for reporting
      var diff := deep_compare_physical(ref_reg,bus_reg,10);
       if diff is not empty {
          diff = diff[1..];
       };
      
      result = append(" Register mismatch.\n",
       "Value in Memory Map does not match ",
       "value read on bus.\n\n",
       addr_string, " Register ", short_name(), reg_file_string,".\n",
       "Memory Map value: ",hex(ref_data),", Bus value: ", hex(read_data),".\n",
       "Mismatch in the following fields:\n",
       "=================================\n",
       diff);
   };  
   
   !_called_by_compare : bool;

    // read and compare    
    
   compare_and_update_body(addr : vr_ad_addr_t, bus_data : list of byte, 
    parent : vr_ad_group,  do_side_effect : bool, 
    print_msgs : bool, do_update : bool, node_info : vr_ad_node_static_info) : bool is {
       _called_by_compare = TRUE;
       // This is the data of the register in the shadow model
       var ref_data_byte : list of byte = 
         fetch_body(addr,bus_data.size(),parent,TRUE,FALSE,node_info);
       _called_by_compare = FALSE;
       // This is the data of the register in the shadow model
       var ref_data      : vr_ad_data_t = pack(packing.low,ref_data_byte);
       // This is the data that was read from the bus, read from DUT
       var read_data     : vr_ad_data_t = 
         pack(packing.low,bus_data[..ref_data_byte.size()-1]);
       var compare_mask  : vr_ad_data_t;
       var addr_width_in_bytes : uint = 
         parent == NULL ? 1 : parent.get_addr_width_in_bytes();
       

       compare_mask = static_info.compare_mask>>(addr*addr_width_in_bytes*8);
       do_update = do_update and static_info.do_update_on_compare;
      
       var read_data_match_shadow : bool = compare_logic(read_data,ref_data,compare_mask);
       if read_data_match_shadow {
           result = TRUE;
       } else {
           // we are here, because read_data does not match shadow model
           var read_data_match_previous : bool = FALSE;
           if parent is a vr_ad_reg_file (f) {
                read_data_match_previous = f.compare_to_previous(
                    parent.get_access_offset(), read_data, compare_mask);
           };
           
           if not read_data_match_previous {
               var err_msg : string = get_err_msg(
                   ref_data<<(addr*addr_width_in_bytes*8),
                   read_data<<(addr*addr_width_in_bytes*8), 
                   compare_mask<<(addr*addr_width_in_bytes*8)
                   ); 
               if parent != NULL and get_access_path().has(it.has_checks == FALSE) {
                   message(NONE,
                           vt.text_style(LIGHT_RED,"ERR_VR_AD01:"), err_msg );
               } else {
                   check that read_data_match_shadow or 
                              read_data_match_previous else 
                     dut_error("ERR_VR_AD01:", err_msg);
              };
           };
       };
       
           
       // Update the register either if the dut_error was ignored or 
       // the mismatch was filtered out by the compare mask
       if do_update and read_data != ref_data {
           var all_f : vr_ad_data_t = ~0;
           write_reg_raw(addr*addr_width_in_bytes*8, read_data,all_f[ref_data_byte.size()*8-1:0]);
       };
       // coverage now, when the register contains the updated data, before masking
       if do_side_effect {
           emit access;
       };
      
       if do_update {
           var rcmask   : vr_ad_data_t;
           if node_info != NULL {
               rcmask = node_info.rcmask;
           } else {
               rcmask = static_info.rcmask;
           };
           // Clear the register if needed
           if rcmask != 0 {
               var tvalue := get_masked_reg_val(node_info);
               write_reg_val(read_data & ~rcmask);
           };
       };
       
      // Update static_info, write_reg_raw() already updated the value.
      // (but with wrong direction)
      update_static_info(static_info.cur_value, UNDEF, READ, {});
       
       if do_side_effect {
           if me is a vr_ad_reg (r) {
               // the event is emitted after register value is updated,
               // including mask effects
               emit r.reg_updated;
           };
        };
       
      if print_msgs {
          if global.vr_ad_old_message() {
              vr_ad_message(LOW, get_msg(COMPARE));
          } else {
              print_msg(COMPARE);
          };
      };
   };
   
   compare_logic(read_data : vr_ad_data_t, ref_data : vr_ad_data_t, 
                 compare_mask : vr_ad_data_t) : bool is {
      return ((ref_data & compare_mask) == (read_data & compare_mask));
   };
   
    // old method, here only for backward compatability reasons
    get_msg(access_kind : vr_ad_access_t) : string is {
        var parent :=  get_access_parent();
        var addr_string : string = get_abs_addr_string(parent);
        var reg_file_string : string = 
          parent == NULL ? "" : append(" in ", parent);
        var cur_data : vr_ad_data_t = static_info.cur_value;
        var access_string : string = 
          access_kind == UPDATE  ? "Write to " :
          access_kind == COMPARE ? "Compare "  : "Read from ";
        result = append(access_string,addr_string,short_name(),reg_file_string,
                        ", data is: ",hex(cur_data));       
    };
    
    print_msg(access_kind : vr_ad_access_t) is {
        var parent :=  get_access_parent();
        var addr_string : string =
          parent == NULL ? "" :
                          hex("addr ",
                              get_access_path().sum(.get_access_node_offset()));

        var reg_file_string : string = 
          parent == NULL ? "" : append(" in ", parent);
        var cur_data : vr_ad_data_t = static_info != NULL ? 
          static_info.cur_value : read_reg_rawval();
        
        var access_string : string = 
          access_kind == UPDATE  ? "Update" :
          access_kind == COMPARE ? "Compare & Update"  : "Fetch";
        
        vr_ad_msg_info(MEDIUM, access_string,
                       me, 
                       me.static_info != NULL ? me.static_info.access_path
                                              : NULL,
                       append(access_string, " ", short_name(),  
                              reg_file_string,
                              ", ", addr_string, ", data ",hex(cur_data))); 
    };
   
   // Set the direction field in the static_info struct, for coverage
   set_static_info_direction(dir : vr_ad_rw_t) is {
       static_info.direction = dir; 
   };
   
   // Set the path of the access
   set_static_info_parent(parent : vr_ad_group) is {
       static_info.access_path = parent; 
   };
   
    // Reset e model register with the value from the field reset_value
   reset() is only {
       reset_issued = TRUE;
       var tmp_me := me;
       // Unpack the reset_value into me.
       // You must pack it first to get list of bit
       var temp_val := static_info.reset_value[0..get_size_in_bits() - 1];
       var temp_pack := get_packing_option();
       unpack(temp_pack,temp_val, tmp_me);
       if static_info != NULL {
           update_static_info(static_info.reset_value,static_info.cur_value,
                              WRITE, {});
       };
       if global.vr_ad_old_message() {
           message(HIGH, "Register ", me, " has been reset!");
       };
 
       vr_ad_msg_info(HIGH, "Register was reset", me, 
                      append("Register ", me, " has been reset "));
   };
   
   // Reset e model register, Controls whether to reset sticky bits
   reset_severity(rst_kind : vr_ad_reset_severity_t) is {
      var reset_val : vr_ad_data_t;
      if rst_kind == HOT {
         var read_data   : vr_ad_data_t = read_reg_rawval();
         reset_val = read_data & static_info.reset_sticky_bits | 
           static_info.reset_value & ~static_info.reset_sticky_bits;
      } else {
         reset_val = static_info.reset_value;
      };
       write_reg_rawval(reset_val);
       if global.vr_ad_old_message() {
           message(HIGH, "Register ", me, " has been reset!");
       };

       vr_ad_msg_info(HIGH, "Register was reset", me,
                      append("Register ", me, " has been reset "));
   };
   
   get_masked_reg_val(node_info:vr_ad_node_static_info):vr_ad_data_t is {
       result = read_reg_rawval();
       var rmask    : vr_ad_data_t;
       if node_info != NULL {
         rmask = node_info.rmask;
      } else {
         rmask = static_info.rmask;
      };
       
      var rmask_data : vr_ad_data_t = static_info.rmask_default_data;
      if use_global_masks(node_info) { 
          if rmask != (~0).as_a(vr_ad_data_t) {
              result = ((result & rmask) | (rmask_data & ~rmask));
          };
      } else {
          for each (f) in get_fields_info() {
              result[f.fld_fidx+f.fld_size-1:f.fld_fidx] = 
                f.get_field_read_data_according_to_policy(
                    rmask_data[f.fld_fidx+f.fld_size-1:f.fld_fidx],
                    result[f.fld_fidx+f.fld_size-1:f.fld_fidx]);
          };
      }; 
   };
    
   read_reg_val() : vr_ad_data_t is {
       var temp := get_packing_option();
       assert temp != NULL
       else error("get_packing_option() must return a non-NULL value ",
        "in register ",me);
       if in_op {
           return pack(temp,me);
       };
       
       result = get_masked_reg_val(NULL);
   };
   
   read_reg_rawval() : vr_ad_data_t is {
       var temp := get_packing_option();
       assert temp != NULL
         else error("get_packing_option() must return a non-NULL value ",
                    "in register ",me);
       if in_op {
           return pack(temp,me);
       };
       
       create_static_info_if_needed();
       result = pack(temp,me);
   };
   
   write_reg_val(data : vr_ad_data_t) is {
      create_static_info_if_needed();
       
      var tmp_me    :=  me;
      var rvalue    : vr_ad_data_t;
      var read_data : vr_ad_data_t = read_reg_rawval();
      
      rvalue = apply_write_mask(~0,read_data,data,NULL); 
       
      var temp_val := rvalue[0..get_size_in_bits()-1];
      var temp_pack := get_packing_option();
      unpack(temp_pack, temp_val, tmp_me);
      update_static_info(rvalue, read_data, WRITE, %{data});
   };
   
   write_reg_raw(offset : vr_ad_addr_t, data : vr_ad_data_t, 
    mask : vr_ad_data_t) is {
      create_static_info_if_needed();
       
      // var bd_msk : vr_ad_data_t = ~0;
      // if global.vr_ad_manager.bd {
      //     // mask out fields with no backdoor path
      //     for each (p) in static_info.backdoor_paths {
      //         bd_msk[p.e_rb:p.e_lb] = 0;
      //     };
      //     mask = mask & (~bd_msk);
     //  };

      var tmp_me := me;
      var bits_size   : uint         = get_size_in_bits();
      var read_data   : vr_ad_data_t = read_reg_rawval();
      var cdata : vr_ad_data_t = 
        ((data & mask) << offset) | read_data & ~(mask<<offset);
      var temp_val    : list of bit  = cdata[0..bits_size-1];
      var temp_pack   : pack_options = get_packing_option();
      unpack(temp_pack, temp_val, tmp_me);
      update_static_info(data[bits_size-1:0], static_info.cur_value, WRITE, %{data});
   }; 
   
   write_reg_rawval(data : vr_ad_data_t) is {
      create_static_info_if_needed();
       
      var tmp_me := me;
      var temp_pack   : pack_options = get_packing_option(); 
      var bits_size   : uint         = get_size_in_bits();
      var temp_val    : list of bit  = data[0..bits_size-1];
      unpack(temp_pack, temp_val, tmp_me);      
      update_static_info(data[bits_size-1:0], static_info.cur_value, WRITE, %{data});
   }; 
   
   uninitialized():bool is { 
       #ifdef VR_AD_ON_SETUP_STATIC_INFO {
           result = static_info == NULL;
       };
       
       #ifdef VR_AD_ON_DEMAND_STATIC_INFO {
           result = p_ad is empty;
       };
   };       
       
   // update my p_ad
   copy():vr_ad_reg_base is also {
       //in_model field represents a "model register". It is set to TRUE
       //by the update_parent_ad but should not remain true when the register
       //is copied.
       result.in_model = FALSE;
   };
    
   package update_parent_ad(ad_item : vr_ad_base) is {
      in_model = TRUE;
      if uninitialized() {
          if ad_item is a vr_ad_group (g) {
              packing_mode = g.packing_mode;
          };
          
          #ifdef VR_AD_ON_SETUP_STATIC_INFO { 
              create_static_info(ad_item);
          }; 
          
          if not static_info.p_ad.has(it == ad_item) {
               static_info.p_ad.add(ad_item);
          };
          #ifdef VR_AD_ON_DEMAND_STATIC_INFO {
              if not static_info.p_ad.has(it == ad_item) {
                  static_info.p_ad.add(ad_item);
              };
              reset_value = compute_reset_value();
          
              //hook for the user to update the reset value
              update_reset_value();
          };
      } else {
          if static_info != NULL {
              if not static_info.p_ad.has(it == ad_item) {
                  static_info.p_ad.add(ad_item);
              };
          };
      };  
   };
    
   get_static_info():vr_ad_reg_static_info is {
       create_static_info_if_needed();
       return static_info;
   };
    
   create_static_info_if_needed() is {
       if static_info == NULL {
           create_static_info(NULL);
           
           if reset_issued {
               update_static_info(static_info.reset_value,static_info.cur_value, WRITE, {});
           };
       };
   }; 
    
   copy_static_info(from_reg:vr_ad_reg_base) is {
       
       
       static_info = from_reg.get_static_info().copy();
       
       #ifdef VR_AD_ON_DEMAND_STATIC_INFO {
           reset_value = from_reg.reset_value;
           if p_ad != from_reg.p_ad {p_ad = from_reg.p_ad.copy();};
           if abs_addr != from_reg.abs_addr {abs_addr = from_reg.abs_addr.copy();};
           if indirect_info != from_reg.indirect_info {
               indirect_info = from_reg.indirect_info.copy();
           };
       };
   };
     
   #ifdef VR_AD_ON_DEMAND_STATIC_INFO { 
    
   //internal method - compute the register reset value without creating
   //the static info
   compute_reset_value():vr_ad_data_t is {
       var ind := vr_ad_manager.all_reg_kinds.key_index(me.kind);
       if ind != UNDEF {
           return vr_ad_manager.all_reg_reset_vals[ind];
       };
       
       
       var rf_st : rf_struct = rf_manager.get_exact_subtype_of_instance(me);
       var fld_idx:int;
       var bi : int; 
       var size_in_bits := get_size_in_bits();
       var fld_size:int;
       
       bi = packing_mode == packing.high ? size_in_bits : 0;
       
       for each (f) in rf_st.get_fields() {
           if f.is_physical() {
               fld_size = vr_ad_manager.get_size_of_field(me,f,0);
               
               if packing_mode == packing.high {
                   fld_idx = bi - fld_size;
                   bi -= fld_size;
               } else {
                   fld_idx = bi;
                   bi += fld_size;
               };
               
               var fld_reset_val := get_field_reset_value(f);
               result[fld_idx+fld_size-1:fld_idx] = fld_reset_val;
           };
       };
       
       vr_ad_manager.all_reg_kinds.add(me.kind);
       vr_ad_manager.all_reg_reset_vals.add(result);
   };
    
   get_field_reset_value(f:rf_field):vr_ad_data_int is {
       var name:string = f.get_name();
       var fld_type:rf_type = f.get_type();
       var val:string;
       var full_name:string = append(me.kind,name);
       
       var ind := vr_ad_manager.all_reg_field_names.key_index(full_name);
       if ind != UNDEF {
           val = vr_ad_manager.all_reg_field_reset_vals[ind];
       };
       
       if val == "" {
           result = 0
       } else {
           if fld_type is a rf_enum (enm) {
               // Extract the enum value from the string I got
               var temp_val := enm.get_item_by_name(val);
               assert temp_val != NULL else
                 error("Wrong reset value.\n",
                       val," is not a legal reset value for the field - \"",name,"\" in register ",me);
               result = temp_val.get_value();
           } else if fld_type is a rf_bool {
               assert val == "TRUE" or val == "FALSE" else
                 error("Wrong reset value.\n",
                       val," is not a legal reset value for the field - \"",name,
                       "\" in register ",me);
               result = val.as_a(bool).as_a(vr_ad_data_t);
           } else {
               result = val.as_a(vr_ad_data_int);
           };
       };
   };
   
   };--#ifdef
   
   // get p_ad
   get_parents() : list of vr_ad_base is {   
       if static_info != NULL {
           result = static_info.p_ad;
       } else {
           #ifdef VR_AD_ON_DEMAND_STATIC_INFO {
               result = me.p_ad;
           };
       };
   };
    
   package update_address(addr : vr_ad_addr_t, ad_item : vr_ad_base) is {
       var abs_addr_inst := new vr_ad_abs_addr with {
           .address = addr;
           .map = ad_item;
       };
       static_info.abs_addr.add(abs_addr_inst);
   };
   
   attach(ad_item : vr_ad_base) is {
       static_info.observers.add(ad_item);
   };
   detach_ad_item(ad_item : vr_ad_base) is {
       static_info.observers.delete(static_info.observers.first_index(it == ad_item));
    };
    
    package notify(direction : vr_ad_rw_t) is {
       for each (o) in static_info.observers {
          o.indirect_access(direction,me);
       };
    }; 
    
    is_indirect(map : vr_ad_map) : bool is {
       for each (i) in static_info.indirect_info {
          if i.indirect_in_maps.has(it == map) {return TRUE};
       };
    };
    
    get_indirect_seq_name(map : vr_ad_map) : vr_ad_sequence_kind is {
       for each (i) in static_info.indirect_info {
          if i.indirect_in_maps.has(it == map) {return i.indirect_seq_name};
       };
    };
    
    get_indirect_addr(map : vr_ad_map) : vr_ad_addr_t is {
       result = UNDEF;
       for each (adrs) in static_info.abs_addr {
          if adrs.map is a vr_ad_reg_file (regf) { 
             if regf.indirect_in_maps.has(it == map) {
                return adrs.address;
             };
          };
       };
    };
    
    //a simple getter
    get_list_of_abs_addr():list of vr_ad_abs_addr is {
        result = static_info.abs_addr;
    };
    
    //clear the list
    clear_abs_addr() is {
        static_info.abs_addr.clear();
    };
    
   // Returns the first address correspond to the map    
    get_abs_addr(map : vr_ad_map) : vr_ad_addr_t is {
       result = UNDEF;
       for each (adrs) in static_info.abs_addr {
          if map == NULL or adrs.map == map {
             return adrs.address;
          };
       };
    };
   
   // Returns all addresses corespond to the map
   get_abs_addrs(map : vr_ad_map) : list of vr_ad_addr_t is {
       for each (adrs) in static_info.abs_addr {
           if (adrs.map == map or map == NULL) {result.add(adrs.address)};
       };
   };
    
    //getters of static_info/register fields
    get_fields_info():list of vr_ad_reg_field_info is {
        result = get_static_info().fields_info;
    };
    get_reset_value() : vr_ad_data_t is {
        result = static_info.reset_value;
    };
    get_wmask() : vr_ad_data_t is {
        result = get_static_info().wmask;
    };
    get_map_info() : list of vr_ad_node_static_info is {
        result = get_static_info().map_info;
    };
    get_rmask() : vr_ad_data_t is {
        result = get_static_info().rmask;
    };
    get_rmask_default_data() : vr_ad_data_t is {
        result = get_static_info().rmask_default_data;
    };
    get_rcmask() : vr_ad_data_t is {
        result = get_static_info().rcmask;
    };
    get_w1c_mask() : vr_ad_data_t is {
        result = static_info.w1c_mask;   
    };
    get_w1s_mask() : vr_ad_data_t is {
        result = get_static_info().w1s_mask;
    };
    get_tglmask() : vr_ad_data_t is {
        result = static_info.tglmask;        
    };
    get_compare_mask() : vr_ad_data_t is {
        result = get_static_info().compare_mask;
    };
    get_backdoor_path() : string is {
        result = get_static_info().backdoor_path;
    };
    get_p_ad() : list of vr_ad_base is {
        result = static_info.p_ad;
    };
    get_observers() : list of vr_ad_base is {
        result = get_static_info().observers;
    };
    get_indirect_info() : list of vr_ad_reg_file is {
        result = static_info.indirect_info;
    };
    get_direction() : vr_ad_rw_t is {
        result = get_static_info().direction;
    };
    get_written_data() : list of byte is {
        result = get_static_info().written_data;
    };
    get_backdoor_paths() : list of vr_ad_backdoor_path_info is {
        result = get_static_info().backdoor_paths;
    };
    get_msg_str() : string is {
        result = get_static_info().msg_str;
    };
    get_backdoor_auto_update() : bool is {
        result = backdoor_auto_update;
    };
    get_fld_reset_val_list() : list of vr_ad_data_t is {
        result = get_static_info().fld_reset_val_list;
    };
    get_msg_on_off() : bool is {
        result = get_static_info().msg_on_off;
    };
    get_do_update_on_compare() : bool is {
        result = get_static_info().do_update_on_compare;
    };
    get_reset_sticky_bits() : vr_ad_data_t is {
        result = get_static_info().reset_sticky_bits;
    };
   
   package update_static_info(cvalue : vr_ad_data_t, prev_value :vr_ad_data_t, 
    direction : vr_ad_rw_t, data : list of byte) is {
      assert static_info != NULL;
      static_info.direction = direction;
      if direction == WRITE or cvalue != static_info.cur_value { 
         static_info.prev_value = 
         direction == WRITE ? prev_value : static_info.cur_value;
         static_info.cur_value = cvalue;
         static_info.written_data = 
           data.size() > static_info.size ? data[0..static_info.size-1] : data;
      };   
   };
   
    //it is unrecommended to use the 'set_*mask' methods, and impossible with
    //user defined or new access policies (e.g. Wo, RWo), except 'UM' policy (user mask)
    //if a specific field access is changed, it's recommended to use it through
    //'change_fld_attributes' method.
   set_wmask(wmask : vr_ad_data_t) is {
       if uses_only_old_masks() {
           static_info.wmask = wmask;
       } else {
           for each (f) in get_fields_info() {
               assert f.fld_mask == UM or f.is_old_mask()
               else error("Modifying register mask fields (e.g. 'wmask') is not allowed with new mask type: ", 
                          f.fld_mask, ".\n\tUse 'change_fld_attribute' method to modify the masks.");
               var fmask:vr_ad_data_t = wmask[f.fld_fidx+f.fld_size-1:f.fld_fidx];
               f.as_a(UM'fld_mask vr_ad_reg_field_info).set_wmask(fmask);
           };
      };
   };
   
   set_rmask(rmask : vr_ad_data_t) is {
       if uses_only_old_masks() {
           static_info.rmask = rmask;
       } else {
           for each (f) in get_fields_info() {
               assert f.fld_mask == UM or f.is_old_mask()
               else error("Modifying register mask fields (e.g. 'rmask') is not allowed with new mask type: ", 
                          f.fld_mask, ".\n\tUse 'change_fld_attribute' method to modify the masks.");
               var fmask:vr_ad_data_t = rmask[f.fld_fidx+f.fld_size-1:f.fld_fidx];
               f.as_a(UM'fld_mask vr_ad_reg_field_info).set_rmask(fmask);
           };
       };
   };
    
   //this methods are kept only for backward compatibility!
   //don't use them with new policies 
   set_rcmask(rcmask : vr_ad_data_t) is {
      for each (f) in get_fields_info() {
          assert f.is_old_mask()
          else error("Modifying register mask fields (e.g. 'rcmask') is not allowed with new mask type: ", 
                     f.fld_mask, ".\n\tUse 'change_fld_attribute' method to modify the masks.");
      }; 
      static_info.rcmask = rcmask;
   };
   set_rw1cmask(rw1cmask : vr_ad_data_t) is {
      for each (f) in get_fields_info() {
          assert f.is_old_mask()
          else error("Modifying register mask fields (e.g. 'w1c_mask') is not allowed with new mask type: ", 
                     f.fld_mask, ".\n\tUse 'change_fld_attribute' method to modify the masks.");
      };
      static_info.w1c_mask = rw1cmask;
   };
   // set wmask for accessing from a specif map
   set_write_mask(wmask : vr_ad_data_t, map : vr_ad_group) is {
      if map == NULL {
         set_wmask(wmask);
         return;
      };
      var i : vr_ad_node_static_info = static_info.map_info.first(.map == map);
      if i == NULL {i = new;i.map   = map};
      i.wmask = wmask;
      static_info.map_info.add(i);
   };
   
   // set rmask for accessing from a specif map
   set_read_mask(rmask : vr_ad_data_t, map : vr_ad_group) is {
      if map == NULL {
         set_rmask(rmask);
         return;
      };
      var i : vr_ad_node_static_info = static_info.map_info.first(.map == map);
      if i == NULL {i = new;i.map   = map};
      i.rmask = rmask;
      static_info.map_info.add(i);
   };
   
   // Set a compare mask. Controls which bits of the register are compared
   set_compare_mask(cmask : vr_ad_data_t) is {
       create_static_info_if_needed();
       static_info.compare_mask = cmask;
   };
   // Set the returned value for read-only registers (reset_value by default)
   set_rmask_default_data(val: vr_ad_data_t) is {
       create_static_info_if_needed();
       static_info.rmask_default_data = val;
   };    
   
   // Only groups and memories have width
   has_width() : bool is {
      return FALSE;
   };
   
   // Set a value for a single field. It ignores the write mask and activates
   // the coverage and the side effects hooks.
   // The write mask is ignored because module eVC can change read-only fields
   // immitating a dut internal register change of a STATUS reg.
   // Modification of the field value is done by calling update(), which calls 
   // post_access()  (user hook). In cases where set_field is called from within post_access - 
   // you might ant to call it with perform_post_access - preventing an endless loop.
    
   set_field(fld_name : string, val : vr_ad_data_t, perform_post_access : bool = TRUE) is {
      var f : vr_ad_reg_field_info = 
        static_info.fields_info.first(.fld_name == fld_name);    
      
       if f == NULL {
           // seems that this field was defined in another subtype
           return;
       };
       //assert f != NULL 
        //else error("Field ",fld_name, " does not exist in ", me);
     
       val = val << f.fld_fidx;
      var tmask : vr_ad_data_t;
      tmask[f.fld_fidx+f.fld_size-1:f.fld_fidx] = ~0;
      // Ignore the write mask
       var ignore_val := vr_ad_manager.ignore_write_mask;
       vr_ad_manager.ignore_write_mask = TRUE;
      var reg_wmask := static_info.wmask;
      static_info.wmask = ~0;
       global.vr_ad_manager.call_post_access = perform_post_access;
       update(0,pack(packing.low,val),pack(packing.low,tmask));
      static_info.wmask = reg_wmask;
       vr_ad_manager.ignore_write_mask = ignore_val;
   };
   
   // Returns TRUE if field has changed
   is_field_changed(fld_name : string) : bool is {
      var f : vr_ad_reg_field_info = 
        static_info.fields_info.first(.fld_name == fld_name);
      
      assert f != NULL 
         else error("Field ",fld_name, " does not exist in ", me);
     
       return static_info.cur_value[f.fld_fidx+f.fld_size-1:f.fld_fidx] !=
        static_info.prev_value[f.fld_fidx+f.fld_size-1:f.fld_fidx]
   };
   
   --======================================================================
   -- Possible Update
   --======================================================================
   possible_update_body(addr: vr_ad_addr_t,data :  list of byte, 
    user_mask : list of byte, parent : vr_ad_group, add : bool) is {
       create_static_info_if_needed();
       
      var addr_width_in_bytes : uint;
      var ndata               : vr_ad_data_t;  // data in numeric form
      // This limitation is because I don't know which byte is address 1
      // It can be the 2nd byte in address width 1 or
      // the 3th byte in address width 2 ...
      assert parent != NULL or addr == 0;
      addr_width_in_bytes = parent == NULL ? 1 : parent.get_width();
      ndata = pack(packing.low,data) << addr*addr_width_in_bytes*8;
      
      // Remove possible value
      if add == FALSE {
         remove_possible_value(ndata);
         return;
      };
      
      // Add possible value
      var read_data   :   vr_ad_data_t = read_reg_rawval();
      var bus_val     :   vr_ad_data_t = ndata;
       
      ndata = get_masked_data(addr,ndata,data,read_data,user_mask,
                              addr_width_in_bytes,NULL); 
      
      if ndata == read_data { 
          //a read-only register
          return;
      };
       
      var psble := new vr_ad_possible_value with {
         .bus_val = bus_val;
      }; 
       
      psble.val = ndata;
      // Unpack the data into me.  
      
      static_info.possible_values.add(psble);
   };
   
   get_possible_values() : list of vr_ad_data_t is {
      return {read_reg_val();static_info.possible_values.val};
   };
   
   get_possible_bus_values() : list of vr_ad_data_t is {
      return static_info.possible_values.bus_val;
   };
   
   add_possible_value(val : vr_ad_data_t, bus_val : vr_ad_data_t) is {
      var psble := new vr_ad_possible_value with {
         .val     = val;
         .bus_val = bus_val;
      };
      static_info.possible_values.add(psble);
   };
   
   remove_possible_value(bus_val : vr_ad_data_t) is {
       var idx : int = 
         static_info.possible_values.first_index(.bus_val == bus_val);
       if idx != UNDEF {
           static_info.possible_values.fast_delete(idx);
       };
   };
   
   --======================================================================
   -- END of Possible Update
   --====================================================================== 

   // This method is called each time a DUT reg change is detected.
   // It updates the e model and print a message
   process_dut_reg_change() @sys.any is {
       var dut_reg_data : vr_ad_data_t = read_reg_val_backdoor();
       var my_data      : vr_ad_data_t = read_reg_rawval();
       var no_mask      : vr_ad_node_static_info;
       no_mask = new vr_ad_node_static_info with {
           .wmask = ~0;
           .rmask = ~0;
       };
       if dut_reg_data != my_data {
           update_wrap(0, pack(packing.low,dut_reg_data),
                       {},NULL,TRUE,FALSE,no_mask);
       };
       
       if global.vr_ad_old_message() {
           message(LOW, "HDL change detected: ",short_name(),
                   ",", " new data is: ",hex(dut_reg_data));
       } else {
           vr_ad_msg_info( LOW, "HDL change detected", me,  
                           append("HDL change detected: ",short_name(),
                                  ",", " new data is: ",hex(dut_reg_data)));
       };
   };
    
    // Handle DUT reg change
   on dut_reg_changed {
      start process_dut_reg_change();
   };
   
   --======================================================================
   
   short_name() : string is {
      return static_info.msg_str;
   };
   
   set_short_name(str : string) is {
      static_info.msg_str = str;
   };
   
   set_msgs(b : bool) is {
       static_info.msg_on_off = b;
   };
   
   package is_msgs_active() : bool is also {
       result = static_info.msg_on_off;
   };
   
   set_compare_update(b : bool) is {
       static_info.do_update_on_compare = b;
   };
   
   update_access_info(kind : vr_ad_access_t, offset : vr_ad_addr_t, 
    data : list of byte, mask : list of byte, parent : vr_ad_group) is {
       create_static_info_if_needed();
       static_info.access_kind   = kind;
       static_info.written_data  = data;
       static_info.access_offset = offset;
       static_info.access_mask   = mask;
       static_info.access_path   = parent;
   };
   
   get_access_kind() :  vr_ad_access_t is {
      result = static_info.access_kind;
   };
   
   get_access_offset() :  vr_ad_addr_t is {
      result = static_info.access_offset;
   };
   
   get_access_data() :  list of byte is {
      result = static_info.written_data;
   };
   
   get_access_mask() : list of byte is {
      result = static_info.access_mask;
   };
   
   get_access_parent() :  vr_ad_group is {
      result = static_info.access_path;
   };
   // Get current value of the register
   get_cur_value() : vr_ad_data_t is {
      result = static_info.cur_value;
   };
    
   // Get previous value of the register
   get_prev_value() : vr_ad_data_t is {
      result = static_info.prev_value;
   };
};


extend vr_ad_reg {
   
   // internal method for generate static information  
   // Note: This method is doplicated here !!!, otherwise constraints on
   // static_info are ignored
   gen_static_info() is {
      static_info = new;
      // gen static_info;
   };
   
   // for coverage
   on access {
       create_static_info_if_needed();
       if not get_access_path().has(not it.has_coverage) {
         emit reg_access;
      };
   };
    
    on reg_updated { 
       create_static_info_if_needed();
       if not get_access_path().has(not it.has_coverage) {
         emit reg_updated_cover;
      };
   };
 };   
};

struct vr_ad_reg_and_val {
    addr : vr_ad_addr_t;
    data : vr_ad_data_t;
};

extend vr_ad_reg_file {
   // When READ operation begins - 
   // save current value, and mark as "register being read"
   auto_update : bool;
      keep auto_update == TRUE;
   !regs_being_read : list of vr_ad_reg_and_val;
    
   set_automatic_update_of_read_start(auto : bool) is {
       auto_update = auto;
   };
    
    !_cur_read_reg : vr_ad_reg_and_val;
    
    // adding to the list
    reg_being_read(reg_addr : vr_ad_addr_t, cur_data : vr_ad_data_t) is {
        
        _cur_read_reg = new with {
            .addr = reg_addr;
            .data = cur_data;
        };
        regs_being_read.add(_cur_read_reg);
    };

    reg_ended_being_read(reg_addr : vr_ad_addr_t) is {
        var item_index := regs_being_read.first_index(it.addr == reg_addr);
        if item_index >= 0 {
            regs_being_read.delete(item_index);
        };
    };
  
     compare_to_previous(reg_addr : vr_ad_addr_t, read_data : vr_ad_data_t, 
                         compare_mask : vr_ad_data_t) : bool is {
         var previous_data := regs_being_read.first(it.addr == reg_addr);
         if previous_data == NULL {return FALSE;};
         
         result = (previous_data.data & compare_mask) == (read_data & compare_mask);
     };
  
};


extend vr_ad_reg_file {
  
    // Mask non-readbale fields when comparing
    mask_non_reable_fields() is {
             for each in get_all_regs() {
            it.set_compare_mask(it.get_rmask()); 
        };
        for each in get_all_reg_files() {
            if it != me {
                it.mask_non_reable_fields();
            };
        };
    };
};




'>
