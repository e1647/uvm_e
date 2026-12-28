## UVC MSI mode checksum: 3597292661
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_sequence_h.e

Title       : Register sequences - API 

Created     : 2003

Description : This file contains fields and methods related register sequences.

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

extend any_sequence_driver {
   // Common interface for RSD layering 
    vr_ad_execute_op(vr_ad_operation) : list of byte @clock is undefined;
};

extend any_env {
   // Enable access to the address map from the environment 
   get_addr_map() : vr_ad_map is empty;
};

// The register sequence driver (RSD)
extend vr_ad_sequence_driver {
   // Pointer to the address map
   // Constrain to NULL, for performance and also - this way the generator 
   // knows this is a pointer and not an instance
   addr_map : vr_ad_map;
    
   // Default BFM sd
   default_bfm_sd : any_sequence_driver;
       keep soft default_bfm_sd == NULL;
    
    
#ifdef VR_AD_RSD_IS_A_TESTFLOW_SEQER {      
    
    // Testflow aspects configruation
    //
    event tf_phase_clock is only @sys.any;

    !last_phase_executed : bool;
    
    // called upon rerun_phase, clean remains from a get_next_item() issued prior the rerun_phase
    tf_to_clean_previous_bfm_call(next_phase: tf_phase_t) : bool is {
        result = FALSE;
    };

    
    // For connecting the RSD to a domain other than DEFAULT, 
    // constrain the tf_domain to domain of choice
    // keep soft tf_domain == ???;
};    
    
    
   // Control whether RSD will update the e model on backdoor access
   bd_write_to_addr_map : bool;
       keep soft bd_write_to_addr_map == TRUE;
   // Control whether RSD will do a compare on READ backdoor access
   bd_compare_with_addr_map : bool;
       keep soft bd_compare_with_addr_map == TRUE;
   // Control whether RSD will read from the e model on backdoor access
   bd_read_from_addr_map : bool;
       keep soft bd_read_from_addr_map == FALSE;
   // List of address spaces
   !addr_spaces : list of vr_ad_sd_space;
   // Controls whether to check if READ operation returns enough data
   chk_receive_enough_data : bool;
       keep soft chk_receive_enough_data;
   
   // RSD Uses PUSH_MODE
   keep bfm_interaction_mode == PUSH_MODE;
  
   event clock is only cycle@sys.any;
   
   // RSD write
   ad_write(addr : vr_ad_addr_t, data : vr_ad_data_t, size : uint) @clock 
     is empty;
   // RSD read
   ad_read(addr : vr_ad_addr_t, size : uint) : vr_ad_data_t @clock is empty;
   // Add space to RSD list
   add_space(space : vr_ad_group, name : vr_ad_space_kind) is empty;
   // Get all RSD space kinds
   get_all_space_kinds() : list of vr_ad_space_kind is empty;
   // Get a space by a space kind
   get_space_by_kind(name : vr_ad_space_kind) : vr_ad_group is empty;
};

struct vr_ad_sd_space {
   space : vr_ad_group;
   name  : vr_ad_space_kind;
   idx   : uint;
};

extend vr_ad_operation {
   keep soft dest_driver == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).dest_driver:NULL);
    keep soft static_item == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).static_item:NULL);
    keep soft backdoor == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).backdoor:FALSE);
    keep soft mask_backdoor == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).mask_backdoor:FALSE);
    keep soft addr_space == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).addr_space:NONE);
    keep soft blocking_access == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).blocking_access:TRUE); 
   
}; 

extend vr_ad_sequence {
   // Use end-of-test mechanism (object to TEST_DONE).
   prevent_test_done   : bool;
       keep soft prevent_test_done == FALSE;
   // Destination BFM sequence driver
   dest_driver         : any_sequence_driver;    
    
   // Pointer to the specific instance of register or register file, where the
   // register type can be uniquely located
   static_item         : vr_ad_base;
    
   // TRUE for backdoor operations
   backdoor            : bool;
    
   // TRUE for using w\r masks during backdoor operations 
   mask_backdoor       : bool;
    keep soft mask_backdoor == FALSE;
    
   // Address space
   addr_space          : vr_ad_space_kind;
    
   // Blocking access
   blocking_access     : bool;
    
   // Map kind
   map_kind            : vr_ad_map_kind;
       keep gen (map_kind) before (kind);
       keep map_kind == value(driver.addr_map.kind);
   // Success flag
   !success            : bool; 
   
    keep soft dest_driver == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).dest_driver:NULL);
    keep soft static_item == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).static_item:NULL);
    keep soft backdoor == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).backdoor:FALSE);
    keep soft addr_space == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).addr_space:NONE);
    keep soft blocking_access == read_only(parent_sequence is a vr_ad_sequence?
        parent_sequence.as_a(vr_ad_sequence).blocking_access:TRUE); 

   // DIRECT or INDIRECT
   mode         : vr_ad_indirect_mode;
        keep soft mode == DIRECT;
   when INDIRECT'mode vr_ad_sequence {
      // The indirect register
      reg : vr_ad_reg;
      // Direction READ or WRITE
      direction : vr_ad_rw_t;
   };

   // Predefined item for "do"ing register operations 
   !op              : REG'op_mode vr_ad_operation;
   // Predefined item for "do"ing memory operations 
   !mem_op          : MEM'op_mode vr_ad_operation;
   // Predefined sequence for indirect access
   !indirect_seq    : INDIRECT'mode vr_ad_sequence;
   
   // performance considerations: the following method reduces 
   // the number of roles.
   do_reg_op(reg : vr_ad_reg, direction : vr_ad_rw_t, 
    static_reg : vr_ad_reg, src : string) @driver.clock is empty;
   
   // perform a memory write
   do_write_mem(addr : vr_ad_addr_t, data : list of byte, 
    mask : list of byte, src : string)  @driver.clock is empty;
   
   // perform a memory read
   do_read_mem(addr : vr_ad_addr_t, num_of_bytes : vr_ad_addr_t, 
    src : string ) : list of byte @driver.clock is empty;
   
   // performance considerations: the following method reduces 
   // the number of roles.
   do_indirect_seq(static_reg : vr_ad_base, 
    direction : vr_ad_rw_t) @driver.clock is empty;
   
   // return whether the operation is indirect.
   // return also the static_item, since it is already calculated here
   indirect_op(direction : vr_ad_rw_t, static_item : vr_ad_base, 
    reg_field : vr_ad_reg, static_reg :* vr_ad_base) : bool is empty;
   
   set_src_location(src : string) is empty;

#ifdef VR_AD_RSD_IS_A_TESTFLOW_SEQER {
    
    // Raise/drop objection at first/last phase
    when MAIN vr_ad_sequence {

        // Raise an objection to TEST_DONE when the first phase is started.
        pre_body() @sys.any is first {
            if prevent_test_done {
                var mgr := driver.tf_get_domain_mgr();
                if mgr != NULL {
                    var cur_phase := mgr.get_current_phase();
                    if mgr.tf_phase_index(cur_phase) == 0 and
                      driver.tf_get_domain_mgr().get_invocation_count(cur_phase) == 1 {
                        // this is the first phase, and it's first time we start it (not after a rerun_phase)
                        driver.raise_objection(TEST_DONE);
                    };
                    if mgr.current_phase_called_by_rerun() and
                      driver.last_phase_executed {
                        // called by rerun, after already been to post_test - restart
                        driver.raise_objection(TEST_DONE);
                        driver.last_phase_executed = FALSE;
                    };
                };
            };
        }; // pre_body()
        
        // Drop the objection when the last phase sequence ends.
        post_body() @sys.any is also {
            if prevent_test_done {
                var mgr := driver.tf_get_domain_mgr();
                if mgr != NULL {
                    if mgr.tf_phase_index(mgr.get_current_phase()) ==
                      (all_values(tf_phase_t).size() - 1) {
                        driver.drop_objection(TEST_DONE);
                        driver.last_phase_executed = TRUE;
                    };
                };
            };
        }; // post_body()  
    };
} #else {
    pre_body() @sys.any is first {
      if prevent_test_done {
         driver.raise_objection(TEST_DONE);
      };
   };
   
   post_body() @sys.any is also {
      if prevent_test_done {
         driver.drop_objection(TEST_DONE);
      };
   };
};
};

extend MAIN vr_ad_sequence {
   keep soft count == 0;
};


'>
    
