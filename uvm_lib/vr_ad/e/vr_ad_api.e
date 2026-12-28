## UVC MSI mode checksum: 2847003689
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_api.e

Title       : Register model - API 

Created     : 2003

Description : This file contains the register model's struct definitions and 
              API methods

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2015 Cadence Design Systems, Inc.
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

import vr_ad_types;
#ifdef VR_AD_RSD_IS_A_TESTFLOW_SEQER {
import uvm_e/e/uvm_e_top.e;
};
#ifdef VR_AD_USE_VR_SET {
import vr_sets/e/vr_sets_top;
};

extend message_tag: [VR_AD_ALLOC];
extend message_tag: [VR_AD_MSG];

#ifndef VR_AD_USE_VR_SET {
type vr_ad_set_policy_t : [RANDOM, FIRST_FIT, BEST_FIT, LAST_FIT];
type vr_ad_set_strategy_type : [random, first_fit, best_fit, last_fit];
};

// vr_ad_node
struct vr_ad_node {
   // Relative offset
   offset           : vr_ad_addr_t;
   // The upper bound
   offset_end       : vr_ad_addr_t;
   // Size of the addressable item in bytes
   size             : vr_ad_size_t;
  // A reference to an addressable item - register, mem, reg_file or map
   ad_item             : vr_ad_base;
   // Depth from top address map
   depth            : uint;
};

// vr_ad_operation
// This struct discribes the operation to be performed on a register/mem
// operation mode is used as a subtype to enable further extensions.
// In like inheritance there is no way to extend the base.
struct vr_ad_operation like any_sequence_item {
   // Operation mode, can be register operation or general address operation
   op_mode              : vr_ad_op_mode;
       keep soft op_mode == REG;
   // Destination ( bfm ) sequence driver for this operation
   dest_driver          :       any_sequence_driver;

   // Operation direction - READ or WRITE
   direction           :       vr_ad_rw_t;   
   // TRUE for backdoor operation
   backdoor            :     bool;

   // TRUE for using w\r masks during backdoor operations 
   mask_backdoor       :     bool;
    keep soft mask_backdoor == FALSE;
    
   // Used to specify the addressable item instance to be access
   static_item         : vr_ad_base;

   // Address used by the bfm sd, filled automatically by the register sd
   address             :     vr_ad_addr_int;
        keep soft address == UNDEF;
   // Address space
   addr_space          : vr_ad_space_kind;

   // Blocking access
   blocking_access     : bool;

   // Byte enable
   byte_enable         : uint;
       keep soft byte_enable == UNDEF;
   // Operation is ended
   !ended              : bool;
   // Operation ended successfully
   !success            : bool;

   // Emitted when operation is started
   event started;
   // Emitted when operation is ended
   event ended;
   
   when REG'op_mode vr_ad_operation {
      // The content of REG operation
      %reg             : vr_ad_reg; 
       keep static_item is a vr_ad_reg (sreg) => soft reg.kind == sreg.kind;
   };
   
   when MEM'op_mode vr_ad_operation {
      // The content of ADDR operation
      %data            : list of byte;
          keep direction == READ => soft data.size() == 0;
      num_of_bytes     : vr_ad_addr_t;
   };
   // Returns reg (if it is REG operation)
   get_reg() : vr_ad_reg_base is empty;
   // Returns the data of the operation in a list of byte
   get_lob_data() : list of byte is empty;
   // Returns the data of the operation in a uint
   get_data() : vr_ad_data_t is empty;
   // Returns the number of bytes to read
   get_num_of_bytes() : vr_ad_addr_t is empty;
   // Sets the data of the operation, takes a list of byte as a parameter
   set_lob_data(data : list of byte) is empty;
   // Sets the data of the operation, takes a uint as a parameter
   set_data(data : vr_ad_data_t) is empty;
   // Call this method to update the success flag
   set_success(s : bool) is empty;
   
   on ended {
      ended = TRUE;
   };
};

// sequence statement
#ifdef VR_AD_RSD_IS_A_TESTFLOW_SEQER {
sequence vr_ad_sequence using 
    testflow = TRUE,
    item = vr_ad_operation,
    created_driver = vr_ad_sequence_driver;
} #else {
sequence vr_ad_sequence using 
    item = vr_ad_operation,
    created_driver = vr_ad_sequence_driver;    
};
// vr_ad_reg_static_info
struct vr_ad_reg_static_info {
   // HDL path for backdoor access
   !backdoor_path      : string;
   // Compare-mask, filter for compare_and_update() 
   !compare_mask       : vr_ad_data_t;
   // Cur value
   !cur_value         : vr_ad_data_t;
   // Register description
   !description        : string;
   // Direction of last access (read or write)
   !direction         : vr_ad_rw_t; 
   // Previous value
   !prev_value        : vr_ad_data_t;
   #ifdef VR_AD_ON_SETUP_STATIC_INFO {
       // Value to be set on reset
       !reset_value        : vr_ad_data_t;
   };
   // Size of the register in bytes
   !size               : uint;    
   // The written data (before masking)
   !written_data      : list of byte; 
};

// Base struct for all addressable items
struct vr_ad_base {
   // Updates the e model
   update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is undefined;
   // Reads from the e model
   fetch(addr : vr_ad_addr_t, size : uint) : list of byte is undefined;
   // Reads from the e model, compares it with a given list of byte and
   // if necessary updates the e model
   compare_and_update(addr : vr_ad_addr_t, 
                                  data : list of byte) : bool is undefined;
   // Reads from the e model, compares it with a given list of byte
   fetch_and_compare(addr : vr_ad_addr_t, 
                                  data : list of byte) : bool is empty;
   // Hook method, called before update() and fetch()
   pre_access(direction : vr_ad_rw_t) is empty;
   // Hook method, called immediatly after update() and fetch()
   post_access(direction : vr_ad_rw_t) is empty;
   // Write backdoor to the HDL
   write_backdoor(addr : vr_ad_addr_t, data : list of byte, mask : bool = FALSE) is undefined;
   // Read backdoor from the HDL
   read_backdoor(addr : vr_ad_addr_t, len : vr_ad_addr_t) : list of byte is undefined;
       
   // Enable checking of X/Z values when reading in backdoor mode
   // For maps/reg files will operate recursively on all items 
   // (default is disabled)
   set_xz_aware() is undefined; 
   // Disable checking of X/Z values when reading in backdoor mode
   // For maps/reg files will operate recursively on all items  
   unset_xz_aware() is undefined;   
   // Whether or not this register is checking X/Z values
   // Use it if overriding the read_reg_val_backdoor method
   is_xz_aware():bool is undefined; 
    
   // Retrieves parent items
   get_parents() : list of vr_ad_base is undefined;
   // Reset the addressable item
   reset() is undefined;
   // Returns the size of the item in bytes
   get_size() : int(bits:*) is undefined;
   // Set a notification, for supporting indirect accesses
   attach(ad_item : vr_ad_base) is undefined;
   // Remove a notification
   detach_ad_item(ad_item : vr_ad_base) is undefined;
   // Notify a register file that indirect access was detected
   indirect_access(direction : vr_ad_rw_t, ad_item : vr_ad_base) is undefined;
   // Returns whether a register / register-file is indirect
   is_indirect(map : vr_ad_map) : bool is undefined;
   // Returns the name of the sequence that performs indirect register access
   get_indirect_seq_name(map : vr_ad_map) : vr_ad_sequence_kind is undefined;
   // Returns the offset of the unmapped register
   get_indirect_addr(map : vr_ad_map) : vr_ad_addr_t is undefined;
   // Get short name
   short_name() : string is empty;
   // Set short name
   set_short_name(str : string) is empty;
   // Get parent item. To be used in pre/post access hooks
   get_access_parent() : vr_ad_group is undefined;
   // Get access path
   get_access_path() : list of vr_ad_group is undefined;
   // Get access kind. To be used in pre/post access hooks
   get_access_kind() : vr_ad_access_t is undefined;
   // Get access offset. To be used in pre/post access hooks
   get_access_offset() : vr_ad_addr_t is undefined;
   // Get access data. To be used in pre/post access hooks
   get_access_data() : list of byte is undefined;
   // Get access mask. To be used in pre/post access hooks 
   get_access_mask() : list of byte is empty;
   // Turns messages on / off
   set_msgs(on_off : bool) is empty;
   // Hook method for changing the printed message
   get_msg(access_kind  :vr_ad_access_t) : string is empty;
      
 
   vr_ad_get_name() : string is empty;
   event access;
    
};

// Register
struct vr_ad_reg_base like vr_ad_base {
   // Register kind
   #ifdef VR_AD_CONST_WHEN {
      const kind               : vr_ad_reg_kind;
   } #else {
      kind               : vr_ad_reg_kind;
   };
   // Static information of the register (masks, ...)
   !static_info       : vr_ad_reg_static_info;
   // Packing option of the register, default is packing.high
   !packing_mode      : pack_options;
    init() is also {
        packing_mode = packing.high;
    };
    post_generate() is also {
        if(packing_mode == NULL) {
            packing_mode = packing.high;
        };
    };
    // Port reference for backdoor write/read 
   // For example, for system-C models
   !port_ref          : inout simple_port of vr_ad_data_t;
   // Access to tlm_reg, via its api
    // might be renamde to hls_reg
   !tlm_reg_api          : vr_ad_tlm_reg_api_u;
   // Access to user defined api
   !ud_api            : vr_ad_ud_api_u;

   #ifdef VR_AD_ON_DEMAND_STATIC_INFO { 
       // The reset_value of the register
       !reset_value       : vr_ad_data_t; 
       
       //a hook to update a reset value of a register (instead of doing it in
       //set_static_info)
       update_reset_value() is empty;
   };
    
   // This method initializes the register information, if it is not created
   // by default.
   create_static_info_if_needed() is undefined; 
   
    // The safe method to access the static info (will be created if NULL) 
   get_static_info():vr_ad_reg_static_info is undefined; 
    
    // Copy all static data, including the data which is under the register (e.g. reset_value)
   copy_static_info(from_reg:vr_ad_reg_base) is undefined; 
    
   // Emitted when DUT register is change (if auto-update is activated)
   event dut_reg_changed;
   
   // Read register content, result is in uint (instead of list of byte)
   read_reg_val() : vr_ad_data_t is empty;
   // Read register content, without applying rmask
   read_reg_rawval() : vr_ad_data_t is empty;
   // Write a uint to a register, applying the wmask
   write_reg_val(data : vr_ad_data_t) is empty;
   // Write a uint to a register, without using wmask. Offset is in bits
   write_reg_raw(bit_offset : vr_ad_addr_t, data : vr_ad_data_t, 
   mask : vr_ad_data_t) is empty;
   // Write a uint to a register, without using wmask
   write_reg_rawval(data : vr_ad_data_t) is empty;  
    
   // Update register attibutes (automatically called)
 ///  update_attributes() is empty;
   // Packing option of the register, taken from the register file
   get_packing_option() : pack_options is empty;   
   // Returns register description
   get_description() : string is empty;
   // Get size in bits
   get_size_in_bits() : uint is empty;

   vr_ad_get_name() : string is {result = kind.as_a(string)};

   // Set static information (description, rmask)
   set_static_info() is empty;
    
   //Get direction of last access (read or write)
   get_direction() : vr_ad_rw_t is empty;
   // Get current value of the register
   get_cur_value() : vr_ad_data_t is empty;
   // Get previous value of the register
   get_prev_value() : vr_ad_data_t is empty;
   // Set register hdl path
   set_backdoor_path(path : string) is empty;
   // Set hdl path of a part of a register
   set_slice_backdoor_path(min_idx : uint, max_idx : uint, path : string) 
     is empty;
   

   // Set a compare mask. Controls which bits of the register are compared
   set_compare_mask(cmask : vr_ad_data_t) is empty;
   // Set the returned value for read-only registers (reset_value by default)
   set_rmask_default_data(val: vr_ad_data_t) is empty;  
   // Activate automatic update on DUT register changes
   set_backdoor_auto_update(do_update : bool) is empty;
   // This method updates the e model when detecting DUT register change
   process_dut_reg_change() @sys.any is empty;
   // Change field attribute
   change_fld_attribute(fld_name : string, 
    new_attr : vr_ad_field_attribute_t) is empty;
   // Set a value for a single field. It ignores the write mask and activates
   // the coverage and the side effects hooks.
   set_field(fld_name : string, val : vr_ad_data_t, perform_post_access : bool = TRUE) is empty;
   // Returns TRUE if field has changed
   is_field_changed(fld_name : string) : bool is empty;
   // Control whether to do an update in the compare
   set_compare_update(update : bool) is empty;
   // Hook method, changing compare logic
   compare_logic(read_data : vr_ad_data_t, ref_data : vr_ad_data_t, 
    compare_mask : vr_ad_data_t) : bool is empty;
   // Hook method for changing the printed dut_error message.
   get_err_msg(read_data : vr_ad_data_t, ref_data : vr_ad_data_t, 
    compare_mask : vr_ad_data_t) : string is empty;
   //get absolute address in map
   get_abs_addr(map : vr_ad_map) : vr_ad_addr_t is empty; 
   
   // Hook method, backdoor write of HDL register
   // see default implementation in vr_ad_reg_backdoor_imp.e 
   write_reg_val_backdoor(data : vr_ad_data_t) is undefined;
   
   // Hook method, backdoor read of HDL register
   // see default implementation in vr_ad_reg_backdoor_imp.e
   read_reg_val_backdoor() : vr_ad_data_t is undefined;
   
   // Hook methods, should be implemented accordingly with the backdoor read implementation
   // see default implementations in vr_ad_reg_backdoor_imp.e
   // Whether backdoor read includes X/Z bits 
   has_x_or_z():bool is undefined; 
   // X bits of the registers
   get_x_bits():vr_ad_data_t is undefined;
   // Z bits of the registers
   get_z_bits():vr_ad_data_t is undefined;
    
   event x_value_read;
   event z_value_read; 
};

struct vr_ad_reg like vr_ad_reg_base {
   
   keep soft kind != NONE;
   // For performance:
   -- keep gen_before_subtypes(kind);
   // Emitted for every access to the register
   event reg_access;
   event reg_updated;
   event reg_updated_cover;
    
#ifndef VR_AD_NO_COVER {    
#ifndef VR_AD_NO_AUTO_COVER {    
   // Coverage group of reg_access
   cover reg_access is {
      item kind using per_instance, 
      ignore= kind == NONE;
      item direction : vr_ad_rw_t = get_direction();
      cross kind, direction;
   };
    cover reg_updated_cover is {
      item kind using per_instance, 
      ignore= kind == NONE;
      item direction : vr_ad_rw_t = get_direction();
      cross kind, direction;
   };
    
    
};
};
    
    event user_defined_reg_cover;
#ifdef VR_AD_USER_TIMED_COVER {    
    cover user_defined_reg_cover is {
      item kind using per_instance, 
      ignore= kind == NONE;
      item direction : vr_ad_rw_t = get_direction();
      cross kind, direction;
   };
};
};

struct vr_ad_group like vr_ad_base {
   // Size of the addressable item in bytes
   size       : vr_ad_size_t;
   // Addressing width in bytes of each address 
   addressing_width_in_bytes      : uint;
       keep soft addressing_width_in_bytes == 1;
   // Controls whether to have a compare check
   has_checks : bool;
       keep soft has_checks == TRUE;
   // Controls whether to collect coverage
   has_coverage : bool;
       keep soft has_coverage == TRUE;
   // Packing option for the registers, default is packing.high
   packing_mode : pack_options;
       keep soft packing_mode == packing.high ;
   // A list of all addressable items mapped inside this object
   !ad_nodes  : list (key : offset) of vr_ad_node;
   // List of register files or address maps to be notified
   !observers : list of vr_ad_base;   
   // parent addressable item
   !p_ad      : list of vr_ad_base;
        attribute p_ad deep_copy = reference;
   // Access kind. To be used in pre/post access hooks
   !access_kind   : vr_ad_access_t;
   // The hirarchical path of register files / maps of the current access
   !access_path   : vr_ad_group;
        attribute access_path deep_copy = reference; 
   // Offset of the access
   !access_offset : vr_ad_addr_t;
   // The data that is currently written
   !access_data   : list of byte;
   // The access mask
   !access_mask   : list of byte;
   // Offset of the current node being accessed
   !cur_node_offset : vr_ad_addr_t;
   // short_name() string
   msg_str   : string;
   // set message string
       keep msg_str == me.to_string();
   // Turn messages on / off
   !msg_on_off : bool;
   
    // If TRUE - whenever adding an item to this map using add_with_offset - 
    // the map size field will be updated to reflect the new addition.
    calculate_size_when_adding : bool;
      keep soft calculate_size_when_adding == FALSE;
    
   // Add an addressable item using the specified offset
   add_with_offset(offset : vr_ad_addr_t,ad_item : vr_ad_base ) is undefined;
   // remove an addressable item
   remove(ad_item : vr_ad_base) is undefined;
   // Returns the address width in bytes
   get_addr_width_in_bytes() : uint is undefined;
   // Returns the address node list of all addressable items
   get_nodes() : list of vr_ad_node is undefined;
   // Returns the address node list of all addressable items (recursively)
   get_all_nodes() : list of vr_ad_node is undefined;
   // Get all address nodes in the specified range
   get_all_nodes_in_range(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) : 
     list of vr_ad_node is undefined;
   // Returns all registers, including unmapped registers
   get_all_regs() : list of vr_ad_reg is undefined;
   // Returns all register files, including unmapped register-files
   get_all_reg_files() : list of vr_ad_reg_file is undefined;
   // Get a node by address
   get_node_by_address(addr : vr_ad_addr_t) : vr_ad_node is undefined;
   
   // Returns the addresses of an item; an item may have no address
   // (not mapped) or several address (mapped in several addresses)
   get_address_by_instance(ad_item : vr_ad_base) : 
                                          list of vr_ad_addr_t is undefined;
    // Get items by address
   get_by_address(addr : vr_ad_addr_t) : vr_ad_base is undefined;
   // Get a register by address 
   get_reg_by_address(addr : vr_ad_addr_t) : vr_ad_reg is undefined;
   // Returns a register file according to the specified address
   get_reg_file_by_address(addr : vr_ad_addr_t) : vr_ad_reg_file is undefined;
   // Returns register of the specified kind, or error if there is more 
   // than one instance of this kind
   get_reg_by_kind(kind : vr_ad_reg_kind) : vr_ad_reg is undefined;
   // Returns all the registers of the specified kind
   get_regs_by_kind(kind : vr_ad_reg_kind) : 
           list of vr_ad_reg is undefined;
   // Returns the register file  of the specified kind, or error if there is more 
   // than one instance of this kind
   get_reg_file_by_kind(kind : vr_ad_reg_file_kind) : vr_ad_reg_file is undefined;
   // Returns all the register files of the specified kind
   get_reg_files_by_kind(kind : vr_ad_reg_file_kind) : 
     list of vr_ad_reg_file is undefined;
   // Returns whether the address is occupied by an addressable item
   is_used(addr : vr_ad_addr_t) : bool is undefined;
   // Ascii report of the addressable item
   report() is undefined;
   // Set wmask for accessing from a specific address
   set_wmask(addr : vr_ad_addr_t, wmask : vr_ad_data_t) is undefined;
   // Set rmask for accessing from a specific address
   set_rmask(addr : vr_ad_addr_t, rmask : vr_ad_data_t) is undefined;
   // Set rcmask for accessing from a specific address
   set_rcmask(addr : vr_ad_addr_t, rcmask : vr_ad_data_t) is undefined;
   // Get offset of the current node being accessed
   get_access_node_offset() : vr_ad_addr_t is undefined;
    
   
   // Mask non-readbale fields when comparing
    mask_non_reable_fields() is undefined; 

   // Power related events
   // To be emitted by the user. 
   // Suggestion - connect them to a uvm_lp_domain_monitor
    event power_down;
    event power_up;
    event power_standby;
    
    power_is_on : bool;
      // assuming we start with power on? or set it on reset?
      keep soft power_is_on == TRUE;
    
    on power_down    {power_is_on = FALSE};
    on power_standby {power_is_on = FALSE};
    on power_up      {power_is_on = TRUE};
};

struct vr_ad_reg_file like vr_ad_group {
   // Register file kind
   #ifdef VR_AD_CONST_WHEN_ALL {
   const kind    : vr_ad_reg_file_kind;
   } #else {
   kind    : vr_ad_reg_file_kind;
   };
    
   // string name of the register file
   name    : string;
   // address of the register file 
   offset  : vr_ad_addr_t;
       keep soft offset == 0;
   // parent map
   !indirect_in_maps  : list of vr_ad_map;
   // Name of the sequence to perform for access
   !indirect_seq_name : vr_ad_sequence_kind;
   // Set the name of the indirect access sequence
   set_indirect_seq_name(kind : vr_ad_sequence_kind) is undefined;
   // The default size of register-file is 0;
   keep soft size == 0;
   vr_ad_get_name() : string is {result = kind.as_a(string)};
    
   // When READ operation begins - 
   // save current value, and mark as "register being read" 
   set_automatic_update_of_read_start(auto : bool) is undefined; 
   reg_being_read(reg_addr : vr_ad_addr_t, cur_data : vr_ad_data_t) is undefined;
   reg_ended_being_read(reg_addr : vr_ad_addr_t) is undefined;

};

type vr_ad_set_kind : [SET_32, SET_INF];
   
struct vr_ad_set {
    size : uint;
       keep soft size == VR_AD_ADDRESS_WIDTH;
    set_kind : vr_ad_set_kind;
      keep set_kind == (size <= 32 ? SET_32 : SET_INF);
    // Returns the first address of the set
    get_address() : vr_ad_addr_t is empty;
    // Returns the size of the set
    get_size() : int(bits:*) is empty;
    #ifndef VR_AD_USE_VR_SET {
    set_policy(n_policy : vr_ad_set_policy_t) is undefined;   
    get_policy() : vr_ad_set_policy_t is undefined;
    };
};
struct vr_ad_map like vr_ad_group {
   // Address map kind
   #ifdef VR_AD_CONST_WHEN_ALL {
   const kind    : vr_ad_map_kind;
   } #else {
   kind    : vr_ad_map_kind;
   };
    keep soft kind == MAP;
   // string name of the address map
   name    : string;
   // All register files related to the address map
   !reg_file_list : list  of vr_ad_reg_file;
   // All registers related to the address map
   !reg_list : list (key : it) of vr_ad_reg_base;
   // The default value of alignment for address allocations
   addr_alignment : vr_ad_addr_t;
        keep soft addr_alignment == 4;
   // Address set of mapped areas
   occupied_addrs  : vr_ad_set;
   // Address set of free areas. 
   // Note: A reg file is considred 'unfree area' even if it contains holes.
   // see 'get_free_space' method to get all free addreeses including holes.  
   free_addrs    : vr_ad_set;
   // Address set of locked areas (by sequences)
   lock_free     : vr_ad_set;
      
   // The default size of an address map is the maximum possible
   keep soft size == 0;
  
   // Add unmapped register file to the address map
   add_unmapped_item(reg_file : vr_ad_reg_file) is empty;
   
   // Allocate addresses for an addressable item and add the item 
   // to the address map
   add_to_addr_map(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t, 
    ad_item : vr_ad_base, alignment : vr_ad_addr_t) : vr_ad_addr_t is empty;
   
   // Lock an addressable item, prevent other sequences from using it
   lock_item(ad_item : vr_ad_base) : bool is empty;
   // Release an addressable item
   release_item(ad_item : vr_ad_base) is empty;
   
   // Allocate addresses from a set
   alloc_from_set(set : vr_ad_set,min_addr : vr_ad_addr_t,
    max_addr : vr_ad_addr_t, min_size : vr_ad_size_t, 
    max_size : vr_ad_size_t, alignment : vr_ad_addr_t) : vr_ad_set is empty;
   // Deallocate addresses into a set
   dealloc_addr_to_set(set : vr_ad_set, min_addr : vr_ad_addr_t, 
                                          max_addr : vr_ad_addr_t) is empty;
   // Deallocate the given set
   dealloc_to_set(set1 : vr_ad_set, set2 : vr_ad_set) is empty;
   // Add address range into a set
   add_segment(set : vr_ad_set, min_addr : vr_ad_addr_t, 
                                           max_addr : vr_ad_addr_t) is empty;
   // Returns whether the address is in the set
   is_in_set(set : vr_ad_set, addr : vr_ad_addr_t) : bool is empty;
   // Returns the union set of set1 and set2
   union(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is empty;
   // Returns the intersection set of set1 and set2
   intersect(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is empty;
   // Returns the subtraction of set2 from set1
   subtract(set1 : vr_ad_set, set2 : vr_ad_set) : vr_ad_set is empty;
   // random, first_fit, or best_fit
    
    
    
   #ifndef VR_AD_USE_VR_SET {
   set_alloc_mode(set : vr_ad_set, mode : vr_ad_set_strategy_type) is empty;
   };
   #ifdef VR_AD_USE_VR_SET {
   set_alloc_mode(set : vr_ad_set, mode : vr_set_strategy_type) is empty;
   };
    
    
    // Returns all the free addresses in the map, including unoccupied areas
   // inside inner reg files/maps
   get_free_space():vr_ad_set is empty;
   vr_ad_get_name() : string is {return(kind.as_a(string))};
    
    
    addr_mask : vr_ad_addr_t;
    keep addr_mask == (~0).as_a(vr_ad_addr_t);

    post_generate() is also {
        set_address_mask(~0);
    };
    set_address_mask(mask : vr_ad_addr_t) is undefined;
    get_address_mask() : vr_ad_addr_t is undefined;

};

//register field info - hold information about register fields
//api methods enable implementation of user-defined access policies
//see implementation of the current policies in file vr_ad_reg_policies_imp.e
struct vr_ad_reg_field_info {
    //The holding register
    reg: vr_ad_reg_base;
    //The name of this register field
    fld_name      : string;
    //The index of the field in the register
    fld_fidx      : uint;
    //The field size
    fld_size      : uint;
    //The field access policy (RW, R, W1C, etc.) 
    fld_mask      : vr_ad_field_attribute_t;
      
    //The following two fields are mainly for user debug/tracking purposes
    //The initial fld_mask, defined in the reg_fld macro line (before
    //possible changes, e.g. by the change_fld_attribute method).
    initial_fld_mask : vr_ad_field_attribute_t;
    
    //previous field access policy
    //(assuming it was changed in change_fld_attributes method, otherwise NONE)
    prev_fld_mask : vr_ad_field_attribute_t;    
    
    //handle register write according to the field policy
    get_field_write_data_according_to_policy(read_data:vr_ad_data_t,
                                             ndata:vr_ad_data_t):vr_ad_data_t is undefined;
    //handle register read according to the field policy
    get_field_read_data_according_to_policy(default_data:vr_ad_data_t,
                                            read_data:vr_ad_data_t):vr_ad_data_t is undefined;
    //hooks for users for specific access policies side effects    
    pre_access(direction: vr_ad_rw_t) is empty;
    post_access(direction: vr_ad_rw_t) is empty;
};
unit vr_ad_tlm_reg_api_u  {};

struct vr_ad_manager {
    #ifdef VR_AD_ON_DEMAND_STATIC_INFO {
        #ifdef VR_AD_ON_SETUP_STATIC_INFO {
            init() is also {
                error("Both VR_AD_ON_SETUP_STATIC_INFO and VR_AD_ON_DEMAND_STATIC_INFO are defined. Use only one of them.");
            };
        };
    };
      
    !update_field : bool; 
    !cur_reg : vr_ad_reg;
    !cur_reg_file : vr_ad_reg_file;

    // multiple drivers
        !update_fields  : list of bool;
    !cur_regs       : list of vr_ad_reg;
    !cur_reg_files  : list of vr_ad_reg_file;
    !bds            : list of bool;
    !rsds           : list of vr_ad_sequence_driver;
    
    init_lists() is {
        rsds.resize(0);
        update_fields.resize(0);
        cur_regs.resize(0);
        cur_reg_files.resize(0);
        bds.resize(0);
        
        for each vr_ad_sequence_driver starting from sys {
            rsds.add(it);
            update_fields.add(FALSE);
            cur_regs.add(NULL);
            cur_reg_files.add(NULL);
            bds.add(FALSE);
        };
    };

    
    // control prints
    !print_messages : list of bool;
    // [0] : read / fetch,
    // [1]: write / update, 
    // [2] : compare / compare_and update, 
    // [3] : read/fetch mem,
    // [4] : write/update mem
    // [5] : compare / compare and update mem 
    init() is also {
        print_messages.resize(6, TRUE, TRUE, TRUE);
    };
    control_messages(status : string, dir : string) is {
        var indx : uint;
        case dir {
            "read"    : {indx = 0};
            "Read"    : {indx = 0};
            "write"   : {indx = 1};
            "Write"   : {indx = 1};
            "compare" : {indx = 2};
            "Compare" : {indx = 2};
        };
        print_messages[indx] = status == "add" ? TRUE : FALSE;
    };                 
};
extend global {
   vr_ad_manager :vr_ad_manager;
   init() is also {
      vr_ad_manager = new;
   };
};

extend sys {
    connect_pointers() is also {
        global.vr_ad_manager.init_lists();
    };
};

type vr_ad_sc_reg_api_kind : [NONE, TLM_REG_API];

// api per memory, access to a register - based on register offset
unit vr_ad_ud_reg_memory_api_u {
    kind       : vr_ad_sc_reg_api_kind;
};

// api per register
unit vr_ad_ud_api_u  {
    kind       : vr_ad_sc_reg_api_kind;
    p_reg_file : vr_ad_reg_file;
    reg        : vr_ad_reg;
    !p_vr_ad_ud_reg_memory_api_u : vr_ad_ud_reg_memory_api_u;
    
    // To be extended per api
    read()  : vr_ad_data_t is {};
    write(data :  vr_ad_data_t ) is {};
    
    read_field(f_name : string) : vr_ad_data_t is {
        // @@ some info here
    };
    write_field(f_name : string, data :  vr_ad_data_t ) is {
        msg_info(MEDIUM, append("Writing field ", f_name, " ", data),   me); 
    };

    // hdl_path to read/write field api
    get_read_field_path() : string is {};
    get_write_field_path() : string is {};
};

'>

