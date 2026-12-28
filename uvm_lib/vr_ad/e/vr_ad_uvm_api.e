## UVC MSI mode checksum: 2018238731
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_uvm_api.e

Title       : VR_AD UVM API

Created     : 2012

Description : vr_ad package extensions to the uvm e api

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

  
  vr_ad hierarchy:
    
  - There can be several vr_ad_maps under sys (directly or not directly)
  - Under each map there are files, memory and registers
     - "under" meaning mapped! not instatiated
 
<'
import vr_ad/e/vr_ad_top;

extend handle_info {
    #ifndef SPECMAN_VERSION_14_10_OR_LATER {
        full_path : string;
    };
};

extend sn_uvm_simvision_interface {
        
    base_vr_ad_map      : rf_like_struct;
    base_vr_ad_mem      : rf_like_struct;
    base_vr_ad_reg_file : rf_like_struct;
    base_vr_ad_reg      : rf_like_struct;

    init_base_types() is also {
         base_vr_ad_map      = rf_manager.get_struct_by_name("vr_ad_map").unsafe();
         base_vr_ad_mem      = rf_manager.get_struct_by_name("vr_ad_mem").unsafe();
         base_vr_ad_reg_file = rf_manager.get_struct_by_name("vr_ad_reg_file").unsafe();
         base_vr_ad_reg      = rf_manager.get_struct_by_name("vr_ad_reg").unsafe();
    };
    
    is_vr_ad_type(rfs : rf_struct) : bool is {
        if rfs.is_contained_in(base_vr_ad_map)      {result = TRUE};  
        if rfs.is_contained_in(base_vr_ad_mem)      {result = TRUE};  
        if rfs.is_contained_in(base_vr_ad_reg_file) {result = TRUE};  
        if rfs.is_contained_in(base_vr_ad_reg)      {result = TRUE};  
    };
    
    is_vr_ad_group(rfs : rf_struct) : bool is {
        if rfs.is_contained_in(base_vr_ad_map)      {result = TRUE};  
        if rfs.is_contained_in(base_vr_ad_reg_file) {result = TRUE};  
    };
    
    is_of_type(rfs : rf_struct, base_type : epi_uvm_object_type): bool is also {
        if base_type == epi_uvm_register {
            return is_vr_ad_type(rfs);
        };
    };
    

    
    // fill vr_ad children, add them to handles list
    
    fill_children(handle : int) is also {
        var handle_item := handles[handle].item;
        var child_index  : int;
        var child_name   : string;

        // if the handle is of a map or a register file - get its direct children
        if handle_item is a vr_ad_map (vag) {
            var children := vag.get_nodes().ad_item;
            for each (r_child) in children {
                child_index = handles.key_index(r_child);
                var parent_unit:= r_child.get_unit();
                if child_index == UNDEF {
                    // child is not yet in handles list, so add it
                    child_name = str_split(r_child.to_string(), " ")[0];
                    add_handle(r_child, epi_uvm_register, child_name);
                    child_index = handles.size()-1;
                };
                if r_child is a vr_ad_reg_file (rf) {
                    handles[child_index].full_path = uvm_find_path(parent_unit, NULL, rf, handle, child_index);
                };
                handles[handle].registers_children.add(child_index);   
            };
        };

        if handle_item is a vr_ad_reg_file (vag) {
            var children := vag.get_nodes().ad_item;
            
            var all_fields := rf_manager.get_exact_subtype_of_instance(handle_item).get_declared_fields();
            var r_fields : list of rf_field;
            var r_lfields : list of rf_field;

            for each in all_fields {
                // if it is a vr_ad_reg
                if it.get_type() is a rf_when_subtype (ws) and
                  ws.get_when_base().get_name() == "vr_ad_reg" {    
                    r_fields.add(it);
                };
                
                // if it is a list of vr_ad_reg
                if it.get_type() is a rf_list (l) and
                  l.get_element_type() is a rf_when_subtype (ws) and
                  ws.get_when_base().get_name() == "vr_ad_reg" {    
                    r_lfields.add(it);
                };
            };
            var l_ctrs : list of uint;
            for i from 0 to r_lfields.size()-1 {l_ctrs.add(0)};
            
            for each (r_child) in children {
                child_index = handles.key_index(r_child);
                if child_index == UNDEF {
                    // child is not yet in handles list, so add it
                    child_name = str_split(r_child.to_string(), " ")[0];
                    add_handle(r_child, epi_uvm_register, child_name);
                    child_index = handles.size()-1;
                };
                
                // find full path - name of field                
                for each in r_fields {
                    if it.get_type() == rf_manager.get_exact_subtype_of_instance(r_child) {
                        handles[child_index].full_path = append(handles[handle].full_path, ".",
                                                                it.get_name() );
                        break;
                    };
                };
                if handles[child_index].full_path == "" {
                    for each in r_lfields {
                        if it.get_type().as_a(rf_list).get_element_type() ==
                          rf_manager.get_exact_subtype_of_instance(r_child) {
                            handles[child_index].full_path = append(handles[handle].full_path, ".",
                                                                it.get_name(), "[", l_ctrs[index],"]" );
                            l_ctrs[index] += 1;
                        };
                    };
                };
                
                handles[handle].registers_children.add(child_index);   
            };
        };

        // if the handle is of a register - get its fields
        if handle_item is a vr_ad_reg (vag) {
            if vag.vr_ad_short_fields_info is empty {
                vag.fill_short_info();
            };
            for each (r_child) in vag.vr_ad_short_fields_info {
                child_index = handles.key_index(r_child);
                if child_index == UNDEF {
                    // child is not yet in handles list, so add it
                    child_name = r_child.name;
                    add_handle(r_child, epi_uvm_register, child_name);
                    child_index = handles.size()-1;
                };
                handles[child_index].full_path = append(handles[handle].full_path, ".", r_child.name);
                handles[handle].registers_children.add(child_index);   
            };
        };

        
        
        // handle is non vr_ad type. Find all maps
        var maps     := each vr_ad_map starting from handles[handle].item;

        for each (map) in maps.reverse() {
            child_index = handles.key_index(map);
            if child_index == UNDEF {
                
                // find the e path
                var parent_unit:= map.get_unit();
                
                child_name = map.to_string();
                add_handle(map, epi_uvm_register, child_name);
                child_index = handles.size()-1;
                handles[child_index].full_path = uvm_find_path(parent_unit, map, NULL, handle, child_index);
                handles[handle].registers_children.add(child_index); 
            };
        };
    };
    
      
    uvm_find_path(p_unit    : any_unit,
                  map       : vr_ad_map,
                  r_file    : vr_ad_reg_file,
                  p_index   : uint,
                  new_index : uint) : string is {
        
        var all_fields := rf_manager.get_struct_of_instance(p_unit).get_declared_fields();
        var s_type : string;
        if map != NULL {s_type = "vr_ad_map"};
        if r_file != NULL {s_type = "vr_ad_reg_file"};
        
        if p_unit != NULL {
            for each in all_fields {
                if it.get_type() is a rf_when_subtype (ws) and
                  ws.get_when_base().get_name() == s_type {
                    result = append(p_unit.e_path(), ".", it.get_name());
                    if new_index > 1 and
                      handles[new_index-1].full_path != result {
                        return (result);
                    };
                };
            };
        }; // if p_unit != NULL {

    };
    
#ifdef SPECMAN_VERSION_13_10_OR_LATER {
    uvm_get_property_uint(property : epi_uvm_int_property, handle : int) : uint is also {
        
        if handles[handle].kind == epi_uvm_register {

            var reg_item := handles[handle].item;

          
            if property == epi_uvm_prop_reg_addr {
               result = UNDEF;
                if reg_item is a vr_ad_reg_base (vab) {
                    //TBD: decide which map
                    result = vab.get_abs_addr(NULL);
                };
                if reg_item is a vr_ad_reg_file (vaf) {
                    //TBD: decide which map
                    result = vaf.get_address();
                };
            }; 
            if property == epi_uvm_prop_reg_value {
                result = UNDEF;
                if reg_item is a vr_ad_reg (var) {
                    result = var.read_reg_rawval();
                };
                if reg_item is a vr_ad_reg_field_short_info (vaf) {
                    result = vaf.get_value();
                };
            };
            
            if property == epi_uvm_prop_reg_field_width {
                if reg_item is a vr_ad_reg_field_short_info (vaf) {
                    result = vaf.get_width();
                };  
            };
        };
    }; 
    
    uvm_get_property_string(property : epi_uvm_str_property, handle : int) : string is also {

        if handles[handle].kind == epi_uvm_register {

            var reg_item := handles[handle].item;
            
            case property {

                epi_uvm_prop_name : { 
                    result = handles[handle].name;
                    if reg_item is a vr_ad_reg_field_short_info (vfi) {
                        result = append(result, vfi.f_bits);
                    };
                }; 
                epi_uvm_prop_object_type : {
                    if reg_item is a vr_ad_map {result = "address map"};
                    if reg_item is a vr_ad_reg {result = "register"};
                    if reg_item is a vr_ad_reg_file {result = "register file"};
                    if reg_item is a vr_ad_reg_field_short_info {result = "register field"};
               };
                
                epi_uvm_prop_instance_path : {                
                    result = handles[handle].full_path;
                    if result == "" {
                        result = append(handles[handle].item.get_unit().e_path());
                    };
                }; 
                epi_uvm_prop_reg_addr_s : {
                    result = append("NA");
                    if reg_item is a vr_ad_reg_base (vab) {
                        //TBD: decide which map
                        result = append("'h", str_hex(vab.get_abs_addr(NULL)));
                    };
                    if reg_item is a vr_ad_reg_file (vaf) {
                        //TBD: decide which map
                        result = append("'h", str_hex(vaf.get_address()));
                    };
                }; 
                epi_uvm_prop_reg_value_s : {
                    result = append("NA");
                    if reg_item is a vr_ad_reg (var) {
                        result = append("'h", str_hex(var.read_reg_rawval()));
                    };
                    if reg_item is a vr_ad_reg_field_short_info (vaf) {
                        result = append("'h", str_hex(vaf.get_value()));
                    };
                };
                epi_uvm_prop_reg_acces_policy : {
                    if handles[handle].item is a vr_ad_reg_field_short_info (vr) {
                        result = append(vr.get_access_policy());   
                    };
                };
                epi_uvm_prop_reg_field_type_s {
                    if handles[handle].item is a vr_ad_reg_field_short_info (vr) {
                        result = vr.get_f_type();   
                    }; 
                };
            }; 
        };
    }; 
};
};

extend vr_ad_reg_file {
    get_address() : vr_ad_addr_t is {
        result = UNDEF;
        
        if me.get_parents() is empty {
            return UNDEF;
        };
          
        var p :=  me.get_parents()[0];
        
        if p is a vr_ad_group (vag) {
            var addresses := vag.get_address_by_instance(me);
            if addresses is not empty {
                result = addresses[0];
            };
        };
    };
};


struct vr_ad_reg_field_short_info {
    name    : string;
    f_bits  : string;
    width   : byte;
    p_reg   : vr_ad_reg;
    policy  : vr_ad_field_attribute_t;
    f_type  : string;
    
    get_access_policy() : vr_ad_field_attribute_t is {
        result = policy;
    };
    get_value() : uint is {
        return(p_reg.get_field_data(name));
    };
    get_width() : uint is {
        result = width;
    };
    get_f_type() : string is {
        result = f_type;
    };
};
extend vr_ad_reg {
    !vr_ad_short_fields_info : list of vr_ad_reg_field_short_info;
    
    fill_short_info () is {
        var fields :=
          rf_manager.get_exact_subtype_of_instance(me).get_declared_fields();
        if packing_mode == packing.high {
            fields = fields.reverse();
        };
        var next_bit := 0;
        for each (f) in fields {
            if f.is_physical() {
                var field_packed_size : uint = 
                  global.vr_ad_manager.get_size_of_field(me,f,0);;
            
                var new_info := new vr_ad_reg_field_short_info with {
                    .name = f.get_name();
                    .width = vr_ad_manager.get_size_of_field(me, f, 0);
                    .f_bits = append("[", dec(next_bit + field_packed_size - 1),":",dec(next_bit), "]");
                    .p_reg = me;
                    .f_type = f.get_type().get_name();
                };
                
                var my_type := rf_manager.get_exact_subtype_of_instance(me);
                var rf_method_update :=
                  rf_manager.get_exact_subtype_of_instance(me).get_method(append(kind, "_update_attributes"));
                
                //   rf_manager.get_exact_subtype_of_instance(me).get_method("get_field_access_policy");
                if rf_method_update != NULL {
                    new_info.policy = rf_method_update.invoke_unsafe(me, {FALSE.unsafe(); new_info.name.unsafe()}).unsafe();
                };
            
                
                vr_ad_short_fields_info.add(new_info);
                next_bit += field_packed_size;
            };     
        };
    };
        
    get_field_data(f_name : string) : uint is {
        var f: rf_field = 
          rf_manager.get_exact_subtype_of_instance(me).get_field(f_name);
        if f != NULL {
            return f.get_value_unsafe(me).unsafe();
        };
    };
};

'>
    
    
   
