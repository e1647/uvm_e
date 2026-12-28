## UVC MSI mode checksum: 1740306347
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_sequence.e

Title       : Register sequences, implementation. 

Created     : 2003

Description : This file contains implementation of  methods related to 
              register sequences.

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
#ifdef  VR_AD_NEW_SEQ_NAME {
   define VR_AD_RSD_MAIN_SEQUENCE main_sequence;
} #else {
   define VR_AD_RSD_MAIN_SEQUENCE sequence;
};

#ifndef STANDARD_E {

// The register sequence driver (RSD)
extend vr_ad_sequence_driver {
   #ifdef VR_AD_NEW_SEQ_NAME {
      keep using_new_sequence_naming;
   };
    
    // Enable back-to-back read after write, backdoor
    // Timestap from the last backdoor write
    !last_backdoor_write_timestamp : time;
    !last_backdoor_write_addr      : vr_ad_addr_t;
    !last_backdoor_write_addr_l    : list of vr_ad_addr_t;
  
   send_to_bfm(ad_item:  vr_ad_operation) @clock is only {
       var rslt         : list of byte;
       var reg_item     : vr_ad_reg;         // operation.reg
       var is_reg_op    : bool;
       var e_model_reg  : vr_ad_reg;          // e model register
       var bfm_sd       : any_sequence_driver = ad_item.get_bfm_sd();
       var cur_map      : vr_ad_group ;
       
       global.vr_ad_manager.update_field = FALSE;
       
       if ad_item.addr_space == NONE {
           cur_map = addr_map;
       } else {
           var space := addr_spaces.first(.name == ad_item.addr_space);
           assert space != NULL
             else error("Wrong address space name.\n",
                        me," does not include any ",
                        ad_item.addr_space," map");
           cur_map =  space.space;
       };
      
       if global.vr_ad_old_message() {
           message(HIGH,
                   ad_item.direction == WRITE ? "Write: " : "READ: ",
                   me.to_string() );
       };
      // Update the source location for debuging
      if ad_item.stripe_info != NULL {
         if ad_item.source_location != "" {
            // In case macros were used - update the stripe_info
            ad_item.stripe_info.do_location = ad_item.source_location;
         } else {
            // In case "do op" was used - update the item source_location
            ad_item.source_location = ad_item.stripe_info.do_location 
         };
      };
      
      // Find the e model register (the static_item)
      if ad_item is a REG vr_ad_operation (reg_op) {
          if global.vr_ad_manager.cur_reg != NULL or !reg_op.reg.in_model {
             reg_op.reg.in_op = TRUE;
         };
          
         is_reg_op = TRUE;
         reg_item = reg_op.reg;
         if ad_item.address != UNDEF {
            if ad_item.static_item is a vr_ad_reg (reg){
               e_model_reg = reg; 
            } else  { 
                if global.vr_ad_manager.cur_reg != NULL {
                    e_model_reg = global.vr_ad_manager.cur_reg;
                } else {
                    e_model_reg = cur_map.get_reg_by_address(ad_item.address);
                };
            };
         } else {
            // Update the static_item if it was not updated
            if ad_item.static_item is a vr_ad_group (g) {
               e_model_reg  = g.get_reg_by_kind(reg_op.reg.kind);
            } else if ad_item.static_item is a vr_ad_reg (reg){
               e_model_reg = reg;
            } else { 
                if global.vr_ad_manager.cur_reg != NULL {
                    e_model_reg = global.vr_ad_manager.cur_reg;
                } else {
                    e_model_reg = cur_map.get_reg_by_kind(reg_op.reg.kind);
                };
            };
            
            // Calculate the operation address
            ad_item.address = calc_operation_addr(ad_item,
                                                  cur_map, e_model_reg);
         };
         if e_model_reg.kind != reg_item.kind {
            message(NONE, "Warning: Register kind mismatch.\n",
             "The kind of the register located according ",
             "to the specified static_item or address (",e_model_reg,") does ",
             "not match the kind of register  (",reg_item,
                    ") that was generated ",
             "in operation (",ad_item,"). Probably the ",
             "address or the static_item is wrong in:\n",
             get_source_line(ad_item.source_location));
         };
      };
       
       ad_item.print_msg(FALSE, cur_map);
       
      // The following variable must be set at this point
      // e_model_reg - The static_item that we are going to access.
      // reg_item    - The generated register (data)
      
      assert ad_item.address != UNDEF
        else error("Missing address.\n",
         "RSD did not find address for the operation: ",ad_item);

      if not ad_item.backdoor {
         assert bfm_sd != NULL
           else error("Missing BFM sequence driver.\n",
            "default_bfm_sd is NULL but the sequence is not ",
            "a backdoor register sequence. You must specify the default ",
            "sequence driver or use only backdoor register sequences");
         
          if ad_item is a REG vr_ad_operation (reg_op) {
              // keep value before the access starts
              for each in reg_item.get_parents() {
                 if it is a vr_ad_reg_file (rf) and
                    rf.auto_update and
                    cur_map.get_address_by_instance(rf) is not empty {
                     rf.reg_being_read(reg_item.get_abs_addr(cur_map.as_a(vr_ad_map)) -
                                       cur_map.get_address_by_instance(rf).top(),
                                       e_model_reg.read_reg_val());
                      
                  };
              };
          };
          
          rslt = bfm_sd.vr_ad_execute_op(ad_item);
          if ad_item is a REG vr_ad_operation (reg_op) {
              // remove value from stored values
              for each in reg_item.get_parents() {
                  if it is a vr_ad_reg_file (rf) and
                    cur_map.get_address_by_instance(rf) is not empty  {
                      rf.reg_ended_being_read(reg_item.get_abs_addr(cur_map.as_a(vr_ad_map)) -
                                              cur_map.get_address_by_instance(rf).top());
                  };
              };
          };
      } else { // Backdoor Access
         if is_reg_op { // REG Access
            if ad_item.direction == WRITE {
                // update the last backdoor write timestamp
                last_backdoor_write_timestamp = sys.time;
                last_backdoor_write_addr = ad_item.address;
                last_backdoor_write_addr_l.add(ad_item.address);
                var mask := ad_item.as_a(REG vr_ad_operation).mask_backdoor;
                if mask {
                    e_model_reg.
                      mask_and_write_reg_val_backdoor(reg_item.read_reg_val());
                } else {
                    e_model_reg.write_reg_val_backdoor(reg_item.read_reg_val());
                };
                
               if bd_write_to_addr_map {
                   var bd_mask := e_model_reg.get_bd_mask();
                   if !mask {
                       e_model_reg.
                         update_backdoor(0, 
                                         reg_item.fetch_body(0,
                                                             e_model_reg.get_size(),
                                                             NULL,FALSE,FALSE,NULL),bd_mask);
                   } else {
                       e_model_reg.update(0, pack(packing.low,reg_item.read_reg_rawval()),bd_mask);
                   };
                   
                   
                   if ad_item is a REG vr_ad_operation (reg_op) {
                       if !reg_op.reg.in_model {
                           update_op_bd(ad_item, e_model_reg);
                       };
                   };
               };
            } else {
                // postpone the read, if did write in this cycle
                if (sys.time == last_backdoor_write_timestamp) {
                    if (last_backdoor_write_addr == ad_item.address) or 
                        last_backdoor_write_addr_l.has(it == ad_item.address) {
                        wait cycle;
                        last_backdoor_write_addr_l.clear();
                        last_backdoor_write_addr = 0;
                    };
                };
                if bd_read_from_addr_map {
                  rslt = e_model_reg.fetch(0,e_model_reg.get_size());
               } else {
                  rslt = %{e_model_reg.read_reg_val_backdoor()};
                  if  bd_compare_with_addr_map {
                     compute e_model_reg.compare_and_update(0, rslt);
                  };
               };
            }; // READ reg
             // after read/write - make sure sequence field gets updated value
             if ad_item is a REG vr_ad_operation (reg_op) {
                 if !reg_op.reg.in_model {
                     global.vr_ad_manager.update_field = TRUE;
                 };
             };
         } else {  // MEM Access
            if ad_item.direction == WRITE {
               cur_map.write_backdoor(ad_item.address, ad_item.get_lob_data(),
                                      ad_item.mask_backdoor);
               if bd_write_to_addr_map {
                  cur_map.update(ad_item.address, ad_item.get_lob_data(),{});
               };
            } else {
               rslt = cur_map.read_backdoor(ad_item.address, 
                ad_item.get_num_of_bytes());
               if  bd_compare_with_addr_map {
                  compute cur_map.compare_and_update(ad_item.address, rslt);
               };
            };
         };
      };
       
       // Update the item with the result from READ operation
       if ad_item.direction == READ {
           update_op_data(ad_item, rslt, e_model_reg);
       };
       
       if not ad_item.success {
           if global.vr_ad_old_message() {
               message(LOW, ad_item, " operation failed. ");
           } else {
               vr_ad_msg_info(LOW, "Operation failed", ad_item, 
                        "Operation failed");
           };
       };
       
      
      if ad_item.blocking_access {
          emit ad_item.ended;
      };
       
       ad_item.print_msg(TRUE, cur_map);
       if ad_item is a REG vr_ad_operation (reg_op) {   
             reg_op.reg.in_op = FALSE;
       };
       global.vr_ad_manager.cur_reg = NULL;
       global.vr_ad_manager.cur_reg_file = NULL;
     
       
       if ad_item is a REG vr_ad_operation (reg_op) {
           if !reg_op.reg.in_model {
               var d_idx := vr_ad_manager.rsds.first_index(it == me);
               vr_ad_manager.update_fields[d_idx] = TRUE;
           };
       };

       
   };
    
   // Calculate the address according to the static_item,
   // If a register is mirrored several times, generate the result 
   // from the varias options.
    calc_operation_addr(ad_item : vr_ad_operation, cur_map : vr_ad_group, 
    e_model_reg : vr_ad_reg) : vr_ad_addr_t is {
      var addrs := cur_map.get_address_by_instance(e_model_reg);
      assert addrs is not empty
        else error ("Missing address.\n",
         "No address was found for the operation: ",ad_item,".\n",
         "This error can result from \"doing\" unmapped register (",
         ad_item.static_item,
         ").\nIndirect access must be done only by the write/read reg macro.",
         get_source_line(ad_item.source_location) );
      if addrs.size() == 1 {
         result = addrs[0];
      } else {
          if vr_ad_manager.cur_reg_file != NULL and cur_map is a vr_ad_map (m) {
              // we want the address of cur_reg_file
              for each (addr) in addrs {
                  for each in cur_map.get_address_by_instance(vr_ad_manager.cur_reg_file) {  
                      if vr_ad_manager.cur_reg_file.get_reg_by_address(addr-it) == e_model_reg {
                          result = addr;
                      };
                  };
              };
          } else {
              gen result keeping {
                  it in addrs;
              };
          };
      };
   };
      
    // update operation with real value (considering mask)
    update_op_bd(ad_item : vr_ad_operation,  
                 e_model_reg : vr_ad_reg) is {
        if ad_item is a REG vr_ad_operation (reg_op) {
            var packing_mode   :  pack_options =  reg_op.reg.get_packing_option();
            var data_tmp : list of bit = pack(packing_mode, e_model_reg);
            unpack(packing_mode, data_tmp, ad_item);
        };
    };
    
    
   // On READ, update the operation with the result
   update_op_data(ad_item : vr_ad_operation, data : list of byte, 
                  e_model_reg : vr_ad_reg) is {
       var packing_mode   : pack_options;
       var requested_size : uint;
       var reg_operation  : bool;
       var byte_enable    : uint;
    
       
      if ad_item is a REG vr_ad_operation (reg_op) {
         requested_size = e_model_reg.get_size();
         packing_mode   = reg_op.reg.get_packing_option();
         byte_enable    = ad_item.byte_enable;
         reg_operation  = TRUE;
      } else {
         requested_size = ad_item.get_num_of_bytes();
         packing_mode   = packing.low;
         byte_enable    = ad_item.byte_enable;
      };
      // Need to check if the recieved data equals to the requested.
      if data.size() >= requested_size {
         if reg_operation {
            // Register may not have byte aligned size and therfor 
            // incorrectly unpacked when using packing.high
            var data_tmp : list of bit = pack(packing.low,data);
            var size_in_bits := e_model_reg.get_size_in_bits()-1;
            unpack(packing_mode,data_tmp[0..size_in_bits],ad_item);
         }  else {
            unpack(packing_mode,data,ad_item);
         };
      } else {
         var using_byte_enable : bool;
         // Got less data than expected, if user didn't "play" with 
         // the byte_enable and it is a blocking access - Maybe a user error Error
         if ad_item.blocking_access {
            if byte_enable == ~0 {
               if chk_receive_enough_data {
                  error("Reading operation ",ad_item," - Failed\n",
                   "\tNot enough data was received from ",
                   ad_item.get_bfm_sd(),".vr_ad_execute_op().\n\t(Expected ",
                   requested_size," bytes but received only ",
                   data.size(), " bytes)\n",
                   "Constrain vr_ad_sequence_driver.chk_receive_enough_data to ",
                   "disable this check");
                    } else {
                        if global.vr_ad_old_message() {
                            message(LOW, append("Padding the data of ",
                                                ad_item, 
                                                " since not enough data was",
                                                " received from the BFM."));
                        } else {
                            vr_ad_msg_info(LOW, "Padding", ad_item, 
                                           append("Padding the data of ",
                                                  ad_item, 
                                                  " since not enough data was",
                                                  " received from the BFM."));
                        };
                        ad_item.set_success(FALSE);
                        data.resize(requested_size,TRUE,0,TRUE);
                    };
            } else {
               using_byte_enable = TRUE;
            };
 
             
            // Think of 64 bit addr-base register you can read each 32 bit 
            // separately.
            // The following code supports reading the 2nd half of the reg.
            // The user in this case is expected to return only 32 bit 
            // which will go to the higher bits
            if using_byte_enable {
               var first_relvant_byte_idx : uint = 
               byte_enable[..].first_index(it == 1);
               var shift_data_with_list : list of byte;
               shift_data_with_list.resize(first_relvant_byte_idx);
               data.add0(shift_data_with_list);
            };
            
            if reg_operation {
               // Register may not have byte aligned size and therfor 
               // incorrectly unpacked when using packing.high
               var data_tmp : list of bit = pack(packing.low,data);
               var size_in_bits := e_model_reg.get_size_in_bits()-1;
               unpack(packing_mode,data_tmp[0..size_in_bits],ad_item);
            }  else {
               unpack(packing_mode,data,ad_item);
            };
         };
      };
   };
   
   ad_write(addr : vr_ad_addr_t, data : vr_ad_data_t, size : uint) @clock is {
      VR_AD_RSD_MAIN_SEQUENCE.do_write_mem(addr, pack(packing.low,data)[0..size-1], 
       {}, source_location());
   };
   
   ad_read(addr : vr_ad_addr_t, size : uint) : vr_ad_data_t @clock is {
      result = 
      pack(packing.low,VR_AD_RSD_MAIN_SEQUENCE.do_read_mem(addr,size,  source_location()));
   };
   
   get_source_line(source_location : string) : string is {
       if source_location ~ "/^at line (\d+) in @(\w+)$/" then {
          var fname : string =  
          rf_manager.get_module_by_name($2).get_file_name();
          for each line (l) in file fname {
             if index == $1.as_a(int) - 1 {
                return l;
             };
          };
       };
   };
   
   add_space(space : vr_ad_group, name : vr_ad_space_kind) is {
      var s : vr_ad_sd_space = new;
      s.space = space;
      s.name = name;
      addr_spaces.add(s);
   };
   
   get_static_reg(kind : vr_ad_reg_kind, op : vr_ad_operation, seq : vr_ad_sequence, fail_on_err:bool=TRUE) : 
     vr_ad_reg is {
      var cur_map  : vr_ad_group;
      var cur_space : vr_ad_space_kind;
      var cur_addr : vr_ad_addr_int;
      var cur_item : vr_ad_base;
      if op != NULL {
         cur_space = op.addr_space;
         cur_addr  = op.address;
         cur_item  = op.static_item;
      } else {
         cur_space = seq.addr_space;
         cur_addr  = UNDEF; 
         cur_item  = seq.static_item;
      }; 
      if cur_space == NONE {
         cur_map = addr_map;
      } else {
         cur_map = addr_spaces.first(.name == cur_space).space;
      };
      if cur_addr != UNDEF {
         result = cur_map.get_reg_by_address(cur_addr);
          if fail_on_err {
              assert result != NULL
                else error("No register is located at address ",cur_addr, 
                           " of address map: ", cur_map);
          } else {
              if result == NULL {return NULL};
          };
         
      } else if cur_item != NULL {
         if cur_item is a vr_ad_group (g) {
            result = g.get_reg_by_kind(kind);
         } else {
            result = cur_item.as_a(vr_ad_reg);
             if fail_on_err {
                 assert result != NULL
                   else error("Cannot find register using ",cur_item);
             } else {
              if result == NULL {return NULL};
          };
         };
      } else {
         var static_regs := cur_map.get_regs_by_kind(kind);
         if static_regs.size() == 0 {
             if fail_on_err {
                 error("Cannot find register of kind ",kind, " in ",
                       "the address map: ", cur_map);
             } else {
                 return NULL
             };
         };
         if static_regs.size() > 1 {
             if fail_on_err {
                 error("There are multiple registers of kind \"",kind,
                       "\" in ", cur_map ," \nThe exact instance should be ",
                       "specified when you use the \"write_reg\" or \"read_reg\" syntax. ",
                       "See user guide: \"Writing to a specific instance of a ",
                       "Register\"");
             } else {
                 return NULL;
             };
         };
         result = static_regs[0];
      };
      result.create_static_info_if_needed(); 
   };
   
    get_cond_static_reg(kind : vr_ad_reg_kind, op : vr_ad_operation,
                        seq : vr_ad_sequence, cur_static : vr_ad_reg) :  vr_ad_reg is {
        if cur_static != NULL {
            result = cur_static;
        } else {
          result = get_static_reg(kind, op, seq);
        };
    };
    
    
   get_all_space_kinds() : list of vr_ad_space_kind is {
      return addr_spaces.name;
   };
   
   get_space_by_kind(name : vr_ad_space_kind) : vr_ad_group is {
      var rsd_sps : vr_ad_sd_space =  addr_spaces.first(.name == name);
      if rsd_sps != NULL {
         result = rsd_sps.space;
      };
   };
};

extend vr_ad_sequence {
   
   init() is also {
      success = TRUE;
   };
   set_success(s : bool) is {
      success = s;
   };
   
    do_reg_op_copy(operation:vr_ad_operation,
                   static_reg:vr_ad_reg) @driver.clock is {
        operation.static_item = static_reg;
        do op keeping {it == operation};
    };
    
    do_reg_op(reg : vr_ad_reg, direction : vr_ad_rw_t, static_reg : vr_ad_reg,
              src : string) @driver.clock is {
      do op keeping {
         .reg == reg;
         .direction == direction;
         .static_item == static_reg;
         .source_location == src;
      };
   };
      
   do_indirect_seq(static_reg : vr_ad_base, direction : vr_ad_rw_t
                  ) @driver.clock is {
      do indirect_seq keeping {
         .reg == static_reg;
         .kind == static_reg.get_indirect_seq_name(driver.addr_map);
         .direction == direction;
      };
   };
    
   do_detailed_indirect_seq(static_reg : vr_ad_base, direction : vr_ad_rw_t,
                            operation:vr_ad_operation) @driver.clock is {
       do indirect_seq keeping {
           .reg == static_reg;
           .kind == static_reg.get_indirect_seq_name(driver.addr_map);
           .direction == direction;
           .static_item == NULL;--should not be passed (infinite loop)
           .dest_driver == operation.dest_driver;
           .backdoor == operation.backdoor;
           .mask_backdoor == operation.mask_backdoor;
       };
   };
   
   // update the last sequence
   // when doing "gen op" the parent sequemce is not updated
   update_last_sequence(seq : any_sequence) is {
      global.vr_ad_manager.set_last_sequence(seq);
   };
   
   set_src_location(src : string) is {
      if stripe_info != NULL {
         stripe_info.do_location = source_location();
      };
   };
};

extend vr_ad_operation {
   
   // Source location
   source_location     : string; 
   
   // Set success
   set_success(s : bool) is {
      success = s;
      if parent_sequence != NULL and s == FALSE and
        parent_sequence is a vr_ad_sequence (seq) {
         seq.set_success(FALSE);
      };
   };
   
   
   pre_generate() is also {
      if parent_sequence == NULL {
         parent_sequence = global.vr_ad_manager.get_last_sequence();
      };
   };
   
   
};

};


extend vr_ad_operation {
    get_msg_text(ended : bool) :string is {
        var p        : vr_ad_group;          
        
        result = me.direction == READ ? "Read" :
                                  ended ? "Wrote" :
                                          "Write";
          
        if me is a REG vr_ad_operation (ro) {
            if ro.static_item != NULL {
                result = append(result, " ",
                                  append(ro.static_item));
                p = static_item.get_access_parent();
                if p != NULL then {
                    result = append(result, " in ", p);
                };
            } else {
                result = append(result, ro.reg);
            };
        };
                
        result = append(result, " addr: ", address,
                          " data: ", 
                          direction == WRITE or ended
                              ? append(me.get_data())
                              : "?");        
    };
    print_msg(ended : bool, cur_map : vr_ad_group) is {
        var p        : vr_ad_group; 
        if me is a REG vr_ad_operation (ro) {
            if ro.static_item != NULL {
                p = static_item.get_access_parent();
            };
        };        
        
        if ended then {
            if me is a REG vr_ad_operation (ro) {
                // info of reg access, include reg file in the msg  
                vr_ad_msg_info(HIGH,
                               me.direction == WRITE ?  "Wrote" : "Read",
                               me, p, get_msg_text(ended));      
            } else {
                // info of mem access
                vr_ad_msg_info(HIGH,
                               me.direction == WRITE ?  "Wrote" : "Read",
                               me, get_msg_text(ended)); 
            };
        };
        
#ifdef SPECMAN_VERSION_10_20_OR_LATER {
        if ended then {
            msg_ended(VR_AD_MSG, FULL,
                      me.direction == WRITE ?  "Writing" : "Reading", me) {
                it.body_text = get_msg_text(ended);      
            };
        } else {
            msg_started(VR_AD_MSG, FULL,
                        direction == WRITE ?  "Writing" : "Reading", me) {
               it.body_text = get_msg_text(ended);
            };
        };
};
    };
};
'>
   
