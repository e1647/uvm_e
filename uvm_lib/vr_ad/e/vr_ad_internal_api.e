## UVC MSI mode checksum: 4150997897
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_internal_api.e

Title       : Register model - internal API

Created     : 2012

Description : Undocumented or internal API methods of the register model, 
              not intended to be called by users.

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

extend vr_ad_field_attribute_t : [// Sticky means that the field does not reset in HOT reset
   RWS,   // Read Write sticky
   RS,    // Read Only Sticky
   WS,    // Write Only Sticky
   RW1CS, // Read, Write 1 Clear Sticky
   RCS,   // Read Clear Sticky
   RW1SS]; // Read Write 1 Set Sticky, does not clear bits on 0

type vr_ad_reset_severity_t :    [COLD, HOT];

extend vr_ad_access_t: [POSSIBLE_UPDATE];

extend vr_ad_node {
    // Static info if the item has
   static_info       : vr_ad_node_static_info;
    
   get_static_info():vr_ad_node_static_info is {
       return static_info;
   };
};

struct vr_ad_node_static_info {
   !map               : vr_ad_group;
   !wmask             : vr_ad_data_t;
   !rmask             : vr_ad_data_t;
   !rcmask            : vr_ad_data_t;
   !w1c_mask          : vr_ad_data_t;
   !w1s_mask          : vr_ad_data_t;
   !reset_value       : vr_ad_data_t;
};

struct vr_ad_backdoor_path_info {
   e_lb    : uint;   // e reg left boundary
   e_rb    : uint;   // e reg right boundary
   h_slice : bool;   // has hdl bit slice
   h_lb    : uint;   // hdl left boundary
   h_rb    : uint;   // hdl right boundary
   path    : string; // hdl path
   backdoor_auto_update : bool; // Backdoor automatic update
   p_reg   : vr_ad_reg_base; // Reference to the parent register
};

// vr_ad_abs_addr
// holds absolute address of a register
struct vr_ad_abs_addr {
   address : vr_ad_addr_t;
   map     : vr_ad_base;
      attribute map deep_copy = reference;  
};

extend vr_ad_reg_file {
    // called internaly, adds the registers defined in reg_def to register file
    add_registers() is empty;
};

extend vr_ad_reg_static_info {   
   // Map depend info
   !map_info           : list of vr_ad_node_static_info;
   // Value to be returned when reading write-only register
   !rmask_default_data : vr_ad_data_t;
   
   //fields masks (for R, RW, RW1C, etc.)
   //They are located in this file and not in the user api file
   //because starting from version 12.2 it is recommended to use the new
   //policy api, and not change these fields.
   //legacy code will work as before. 
   // Write mask
   !wmask              : vr_ad_data_t;
   // Read mask
   !rmask              : vr_ad_data_t;
   // Read-Clear mask
   !rcmask            : vr_ad_data_t;
   // Write 1 clear mask
   !w1c_mask           : vr_ad_data_t;
   // Write 1 set mask
   !w1s_mask           : vr_ad_data_t;
   // Write 1 toggle mask
   !tglmask : vr_ad_data_t;
   // Size of the register in bytes
   !size_in_bits       : uint;
   
   #ifdef VR_AD_ON_SETUP_STATIC_INFO { 
       // parent addressable item
       !p_ad              : list of vr_ad_base;
       attribute p_ad deep_copy = reference;
   };
    
   // register files to be notified
   !observers         : list of vr_ad_base;
   
   #ifdef VR_AD_ON_SETUP_STATIC_INFO { 
       // absolute address, register may have more than one address (mirroring)
       !abs_addr          : list of vr_ad_abs_addr;
       // A reference to a register-file that contains the (indirect) sequence name
       !indirect_info     : list of vr_ad_reg_file;
   };   
   
   // Access kind. To be used in pre/post access hooks
   !access_kind   : vr_ad_access_t;
   // The hirarchical path of register files / maps of the current access
   !access_path       : vr_ad_group;
       attribute access_path deep_copy = reference; 
   // Access offset
   !access_offset     : vr_ad_addr_t;
   // The access mask
   !access_mask   : list of byte;
   // Backdoor access information
   !backdoor_paths    : list of vr_ad_backdoor_path_info;
   // short_name() string
   !msg_str           : string;
};

extend vr_ad_base {
    // Reset the addressable item. Controls whether to reset sticky bits
   reset_severity(s : vr_ad_reset_severity_t) is undefined;
    // Store a possible value in the register
   possible_update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is empty;
   // Remove a possible value from a register
   remove_possible_update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is empty;
   // Get the item kind as a string  
   get_kind_string() : string is undefined; 
};



extend vr_ad_reg_base {
    
    // A model register - versus a temp 'sequence' register
    !in_model          : bool;
    
    
    
    //an operation register (a register which can appear a field of
    //REG vr_ad_operation
    !in_op             : bool; 
    
    #ifdef VR_AD_ON_DEMAND_STATIC_INFO { 
        //The following fields have been moved from the static info to the register
        //to enable on-demand creation of the static info
        // parent addressable item
        !p_ad              : list of vr_ad_base;
        attribute p_ad deep_copy = reference; 
        // absolute address, register may have more than one address (mirroring)
        !abs_addr          : list of vr_ad_abs_addr;
        // A reference to a register-file that contains the (indirect) sequence name
        !indirect_info     : list of vr_ad_reg_file;
    };--#ifdef
    
    //a flag to mark a reset of the register (so that we can update properly
    //the static info when creating it)
    !reset_issued      : bool;
    
    //for X/Z    
    !is_xz_aware       : bool;
    
    // Backdoor automatic update
      !backdoor_auto_update : bool;
    
   // Add a possible value
   // (for registers that you don't know exactly when they are updated
   //  after a write access)
   add_possible_value(val : vr_ad_data_t, bus_val : vr_ad_data_t) is empty;
   // Get possible values
   get_possible_values() : list of vr_ad_data_t is empty;
    
    // internal method for updating static information  
   update_reg_attributes(reset_val : vr_ad_data_t, wmask : vr_ad_data_t) is empty;
   // internal method for updating static information  
   update_field_attributes(name : string, attrbs : list of string) is empty;
    
    //the the full list of absolute addresses
    get_list_of_abs_addr():list of vr_ad_abs_addr is undefined;
    
    //clear the list
    clear_abs_addr() is undefined;   
    
    //getters of static_info/register fields 
   //it is recommended to use them rather than accessing directly the static_info
   //fields (more suitable for on demand mode) 
   get_fields_info():list of vr_ad_reg_field_info is empty;    
   get_reset_value() : vr_ad_data_t is empty;
   get_wmask() : vr_ad_data_t is empty;
   get_map_info() : list of vr_ad_node_static_info is empty;
   get_rmask() : vr_ad_data_t is empty;
   get_rmask_default_data() : vr_ad_data_t is empty;
   get_rcmask() : vr_ad_data_t is empty;
   get_w1c_mask() : vr_ad_data_t is empty;
   get_w1s_mask() : vr_ad_data_t is empty;
   get_tglmask() : vr_ad_data_t is empty;
   get_compare_mask() : vr_ad_data_t is empty;
   get_backdoor_path() : string is empty;
   get_p_ad() : list of vr_ad_base is empty;
   get_observers() : list of vr_ad_base is empty;
   get_indirect_info() : list of vr_ad_reg_file is empty;
   get_written_data() : list of byte is empty;
   get_backdoor_paths() : list of vr_ad_backdoor_path_info is empty;
   get_msg_str() : string is empty;
   get_backdoor_auto_update() : bool is empty;
   get_fld_reset_val_list() : list of vr_ad_data_t is empty;
   get_msg_on_off() : bool is empty;
   get_do_update_on_compare() : bool is empty;
   get_reset_sticky_bits() : vr_ad_data_t is empty;
    
    //Register mask methods should preferably not used, because they cannot be used
    //together with new/user defined access policies. See the documentation for
    //alternative ways to do it.
    // Set write mask
    set_wmask(wmask : vr_ad_data_t) is empty;
    // Set read mask
    set_rmask(rmask : vr_ad_data_t) is empty;
    // Set read clear mask
    set_rcmask(rcmask : vr_ad_data_t) is empty;
    // Set write-1-clear mask
    set_rw1cmask(rw1cmask : vr_ad_data_t) is empty;
    
    
};    

extend vr_ad_reg {
   // get_field_access_policy(name : string) : vr_ad_field_attribute_t is {
    //    result = NONE; // default
    //};
};

extend vr_ad_map {
    // address set used internally to locate addressable items
    occupied_addrs_start : vr_ad_set;
    
    // internal - automatic handle of sets:
    !sets_list     : list of vr_ad_set;
    !sets_name     : list of string;
};

'>
