## UVC MSI mode checksum: 3126714924
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_backdoor_imp.e

Title       : Register model - Backdoor operations implementation 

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

// Backdoor auto update - we keep "dummy" path info for port regs
extend vr_ad_backdoor_path_info {
    dummy_path:bool;
};

extend FALSE'dummy_path backdoor_auto_update vr_ad_backdoor_path_info {    
    event path_changed is change('(path)') @sim;
    on path_changed {
        emit p_reg.dut_reg_changed;
    };
};

//limitation: because rise|fall|change in events works only with small scalars
//auto update mechanism of ports does not work if VR_AD_DATA_WIDTH > 32
#ifdef VR_AD_STANDARD_DATA_WIDTH {
extend TRUE'dummy_path backdoor_auto_update vr_ad_backdoor_path_info {    
    event path_changed is change(p_reg.port_ref$) @sim;
    on path_changed {
        emit p_reg.dut_reg_changed;
    };
};
};

extend vr_ad_reg {
    get_bd_mask() : list of byte is {
        var bd_msk : vr_ad_data_t = 0;
        if global.vr_ad_manager.bd {
            // mask out fields with no backdoor path
            for each (p) in static_info.backdoor_paths {
                bd_msk[p.e_rb:p.e_lb] = ~0;
            };
        };
        result = pack(get_packing_option(), bd_msk);        
    };
};

#ifndef STANDARD_E {

    --======================================================================
    -- Backdoor to tlm_reg api
    --======================================================================
method_type vr_ad_read_reg() : vr_ad_data_t ;
method_type vr_ad_write_reg(data :  vr_ad_data_t );

extend vr_ad_tlm_reg_api_u  {
    read  : out method_port of vr_ad_read_reg is instance;
    write : out method_port of vr_ad_write_reg is instance;
    keep bind(read, external); 
    keep bind(write, external); 
    keep read.hdl_path() == "read";
    keep write.hdl_path() == "write";
};
    
    
extend vr_ad_reg_base { 
    --======================================================================
    -- Backdoor Mechanism
    --======================================================================
    
   // Backdoor write implementation
   write_backdoor(offset : vr_ad_addr_t, data : list of byte, mask : bool = FALSE) is {
      if offset != 0 {
          message(NONE,
                  "Offset in register backdoor access must be 0");
      };
       
      if mask { 
          mask_and_write_reg_val_backdoor(pack(packing.low, data));
      } else {
          write_reg_val_backdoor(pack(packing.low, data));
      };
   };
   
   // Backdoor read implementation
   read_backdoor(offset : vr_ad_addr_t, len : vr_ad_addr_t) : list of byte is {
      if offset != 0 {
          message(NONE,
                  "Offset in register backdoor access must be 0");
      };
      result = pack(packing.low,read_reg_val_backdoor());
   };
    
   mask_and_write_reg_val_backdoor(data : vr_ad_data_t) is {
       var read_data   :   vr_ad_data_t = read_reg_rawval();
       write_reg_val_backdoor(get_masked_data(0,data,%{data},read_data,{},0,NULL));
   };
    
   write_reg_val_backdoor(data : vr_ad_data_t) is {    
       if tlm_reg_api != NULL {
           tlm_reg_api.write$(data);
           return;
       }; 
       
       if ud_api != NULL {
           ud_api.write(data);
           return;
       };
      if port_ref != NULL {
          port_ref$ = data;
          return;
      };
       
       assert static_info.backdoor_paths is not empty or
         static_info.backdoor_path != ""
         else error ("Empty HDL path.\n",
                     "Cannot write backdoor register ",me); 
       
       if static_info.backdoor_path != "" {
           '(static_info.backdoor_path)' = data;
       } else {
           for each (p) in static_info.backdoor_paths {
               if p.h_slice {
                   // Write only to the appropriate slice of the signal
                   var temp_val : int(bits:*) = '(p.path)@n';
                   temp_val[p.h_rb:p.h_lb] = data[p.e_rb:p.e_lb];
                   '(p.path)' = temp_val;
               } else {
                   // Write to the entire register
                   '(p.path)' = data[p.e_rb:p.e_lb];
               };
           };
       };
   };

   read_reg_val_backdoor() : vr_ad_data_t is {
       if port_ref != NULL {
           result = port_ref$;
       } else if tlm_reg_api != NULL {
           result = tlm_reg_api.read$();
        } else if ud_api != NULL {
           result = ud_api.read();
       } else {
           assert static_info.backdoor_paths is not empty or
             static_info.backdoor_path != ""
           else error ("Empty HDL path.\n",
                       "Cannot read backdoor register ",me);
           
           result = read_reg_rawval();               
           
           if static_info.backdoor_path != "" {
               result = '(static_info.backdoor_path)';
           } else {
               for each (p) in static_info.backdoor_paths {
                   if p.h_slice {
                       var temp_val : int(bits:*) = '(p.path)@n';
                       result[p.e_rb:p.e_lb] = temp_val[p.h_rb:p.h_lb];
                   } else {
                       result[p.e_rb:p.e_lb] = '(p.path)';
                   };
               };
           };
       };
       
       if is_xz_aware() {
           warn_xz_from_backdoor_read();
       };      
   };
    
   is_xz_aware():bool is {result = is_xz_aware}; 
   set_xz_aware() is {is_xz_aware = TRUE};
   unset_xz_aware() is {is_xz_aware = FALSE};
    
   warn_xz_from_backdoor_read() is {
       var x_data := get_x_bits();
       var z_data := get_z_bits();
       
       if x_data != 0 {	   
           if global.vr_ad_old_message() {
               message(MEDIUM, "Register ", me, " has X values in backdoor read in the following bits: ", bin(x_data));
           };
           
           vr_ad_msg_info(MEDIUM, "Register has X values", me,
                          append("Register ", me, " has X values in backdoor read in the following bits: ", bin(x_data)));
           
           emit x_value_read;
       };
       
       if z_data != 0 {
           if global.vr_ad_old_message() {
               message(MEDIUM, "Register ", me, " has Z values in backdoor read in the following bits: ", bin(z_data));
           };
           
           vr_ad_msg_info(MEDIUM, "Register has Z values", me,
                          append("Register ", me, " has Z values in backdoor read in the following bits: ", bin(z_data)));
           
           emit z_value_read;
       };
   };
    
   has_x_or_z():bool is {
       if port_ref != NULL {
           result = port_ref.has_x() or port_ref.has_z();
       } else {
           assert static_info.backdoor_paths is not empty or
             static_info.backdoor_path != ""
           else error ("Empty HDL path.\n",
                       "Cannot read backdoor register ",me);
           
           if static_info.backdoor_path != "" {
               result = '(static_info.backdoor_path)@x' != 0
                 or '(static_info.backdoor_path)@z' != 0;
           } else {
               for each (p) in static_info.backdoor_paths {
                   if p.h_slice {
                       if '(p.path)@x@n' != 0
                         or '(p.path)@z@n' != 0
                       {
                           return TRUE;
                       };
                   } else {
                       if '(p.path)@x' != 0
                         or '(p.path)@z' != 0 {
                           return TRUE;
                       };
                   };
               };
           };
       };
   };
};

define <vr_ad_mvl_bits'struct_member> "vr_ad implementation of get <xz'name> <XZ'name> bits method" as {
    get_<xz'name>_bits():vr_ad_data_t is {
       if tlm_reg_api != NULL or ud_api != NULL {
           return 0;
       };
        
       if port_ref != NULL {
           if port_ref.has_<xz'name>() {
               var mvl := port_ref.get_mvl_list();
               for each in mvl {
                   if it == MVL_<XZ'name> {
                       result[index:index] = 1;
                   };
               };
           };
       } else {
           assert static_info.backdoor_paths is not empty or
             static_info.backdoor_path != ""
           else error ("Empty HDL path.\n",
                       "Cannot read backdoor register ",me);
           
           if static_info.backdoor_path != "" {
               result = '(static_info.backdoor_path)@<XZ'name>';
           } else {
               for each (p) in static_info.backdoor_paths {
                   if p.h_slice {
                       result[p.e_rb:p.e_lb] = '(p.path)@<xz'name>@n';
                   } else {
                       result[p.e_rb:p.e_lb] = '(p.path)@<xz'name>';
                   };
               };
           };
       };
   };     
};
  
extend vr_ad_reg_base {

   //get_x_bits() and get_z_bits() methods 
   vr_ad implementation of get x X bits method;
   vr_ad implementation of get z Z bits method;
   
   // Set an hdl path for the entire register
   // Usage:
   // 1. set_packdor_path("reg_path");
   // 2. set_backdoor_path("reg_path[1][15:8]");
   set_backdoor_path(path : string) is { 
      set_slice_backdoor_path(0,get_size_in_bits()-1,path); 
   };
   
   // Set an hdl path for a field
   set_field_backdoor_path(field_name : string, path : string) is {
       var field_i := static_info.fields_info.first(.fld_name == field_name);
       // fields defined in "when" are unseen in othesub-types
       //assert field_i != NULL
       //else error("Unknown field. \n",
       //           "Field ",field_name," does not exist in ",me);
       if field_i != NULL {
           set_slice_backdoor_path(field_i.fld_fidx,
                                   field_i.fld_fidx+field_i.fld_size-1, path);
       };
   };
   
   // Set an hdl path for a slice of a register
   set_slice_backdoor_path(min_idx : uint, max_idx : uint, path : string) is {
      //remove dummy backdoor path is one was added
      if static_info.backdoor_paths.size() == 1 and  
         static_info.backdoor_paths[0].dummy_path {
          static_info.backdoor_paths.clear();
      };
       
       var auto_update := backdoor_auto_update;
#ifdef VR_AD_ON_DEMAND_STATIC_INFO {
       // if we are in middle of the run - autoupdate was not assigned, yet.
       // assume as TRUE
       auto_update = TRUE;
};      
       
   
       var f_path : vr_ad_backdoor_path_info;
       var path_s : string = "";
       var h_rb   : uint    = 0;
       var h_lb   : uint    = 0;
       var h_slice : bool   = FALSE;
       
       if path ~ "/(.*)(\[.*])\[(.*):(.*)]/" {
           path_s = append($1,$2);
           h_slice = TRUE;
           h_rb = $3.as_a(uint);
           h_lb = $4.as_a(uint);
       } else {
           path_s = path;
       }; 
       
       f_path = new vr_ad_backdoor_path_info with {
           .e_lb = min_idx;
           .e_rb = max_idx;
           .dummy_path = path == "";
           .backdoor_auto_update = auto_update;
           .path = path_s;
           .h_slice = h_slice;
           .h_rb = h_rb;
           .h_lb = h_lb;
       }; 
       
       
       static_info.backdoor_paths.add(f_path);
       
     //  if auto_update {
           f_path.p_reg = me;         
     // };
       
   };
   
 

   // Activate the backdoor auto-update
   set_backdoor_auto_update(bd_update : bool) is {
       backdoor_auto_update = bd_update;
       
       if static_info != NULL { 
           if bd_update == TRUE and port_ref != NULL and static_info.backdoor_paths is empty {
               //we need to add a dummy 'backdoor path' in case the register uses
               //a port_ref for the auto update mechanism
               set_slice_backdoor_path(0,0,"");
           };
           
           for each (path) in static_info.backdoor_paths {
               path.backdoor_auto_update = bd_update;
               path.p_reg = me;
           };
       };
   };
};

};
'>
