~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_sequence_lib.e

Title       : Sequence Library

Created     : 2003

Description : Useful register sequences:
              1. ALL_REGS_IN_FILE:
                 This sequence gets a register file and accesses all its 
                 registers in the specified order.
              2. CHECK_RESET_VALUES:
                 This sequence checks reset values after a RESET.
              3. CHECK_REGS_ACCESS:
                 This sequence checks that you can access all registers.
Notes       :
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2008-2010 Cadence Design Systems, Inc.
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
//----------------------------------------------------------------------
-------------------------------------------------------------------------*/ 

<'
//----------------------------------------------------------------------
//   This example defines a new sequence - ALL_REGS_IN_FILE.
//   ALL_REGS_IN_FILE sequence lets you access an entire register file.
//   All registers in the register file will be accessed in an ASCENDING,
//   DESCENDING, or RANDOM order.
//   The parameters for the sequence are reg_file_kind, direction,
//   and order. You can also generate a register file outside the sequence
//   and pass it to the reg_file field of the sequence.
//----------------------------------------------------------------------

type vr_ad_ex_access_order : [ASCENDING ,DESCENDING, RANDOM];
extend vr_ad_sequence_kind: [ ALL_REGS_IN_FILE ];

//  This sequence gets a register file and accesses 
//  all its registers in the specified order.

// "Input" - 
//   The access to a registers requires two fields -
//    1) the static item (the item in the shadow model). This item is not 
//       modified during or by the access.
//    2) a temp field of same type - contaiing information specific for 
//       this access. eg, in write access - contain the value to be written
//   
//   When calling this sequence, one should provide either the static_reg_file -
//   a pointer to the reg file in the shadow model,  or - reg_file_kind. In 
//   this case - we find the appropriate reg file in the model, the one of 
//   requested kind
//
//   For write access, if you do not want random values to be written - provide 
//   also a  reg_file. It shall be of kind as the static_reg_file, and contain
//   the values we want to write to the DUT.
//
extend ALL_REGS_IN_FILE vr_ad_sequence {  
   order           : vr_ad_ex_access_order;  // RANDOM, ASCENDING, DESCENDING;
   direction       : vr_ad_rw_t;             // WRITE, READ
   reg_file_kind   : vr_ad_reg_file_kind;    // Register file kind
       keep soft reg_file_kind in driver.addr_map.get_all_reg_files().kind;
    
   // Contains registers to be written. If NULL random values are generated
   reg_file        : vr_ad_reg_file;
       keep soft reg_file == NULL;
   // Reference to the static register file (in the e model) to be accessed
   static_reg_file : vr_ad_reg_file;
       keep soft static_reg_file == NULL;
   
   body() @driver.clock is {
      
       // If did not get a pointer to the reg file (static_reg_file0 - 
       // locate a register file of requested kind, in the e model
       if static_reg_file == NULL {
           // if static_item is specified, search in it
           var searched_item : vr_ad_group = 
             static_item is a vr_ad_group (g) ? g :  driver.addr_map;
           gen static_reg_file keeping {
               it in searched_item.get_reg_files_by_kind(reg_file_kind);
           };
       };
      
       // The access to the registers is implemented by do'ing 
       // vr_ad_operations. The vr_ad_operation has two important fields:
       //   static_reg - the pointer to the register in the shadow model
       //   reg        - temp field, of same type as the static reg.
       //                This field contains the value to be written to DUT,
       //                or, in read access, the value just read from DUT
       // So we create two lists - one of the static_regs (all the registers 
       // in the model), and the other - of all the registers we were 
       // requested to read/write. (if no such regs, if did not get a
       // reg_file as input - the reg field will be randomly generated
      var all_static_regs : list of vr_ad_reg = static_reg_file.get_all_regs();
      var all_regs        : list of vr_ad_reg;
      var idx_list        : list of uint;
   
      if reg_file != NULL {
         all_regs = reg_file.get_all_regs()
      };
      
      for i from 0 to all_static_regs.size() -1 {
         idx_list.add(i);
      };
   
      var my_order        : list of uint;
       
      // Set the access order
      if order == RANDOM {
         // Generate a permutation of the registers
         gen my_order keeping {
             it.is_a_permutation(idx_list);
         }; 
      } else  if order == ASCENDING {
         my_order = idx_list;
      } else {
         my_order = idx_list.reverse();
      };

       
       // Perform the access.
      for each (idx) in my_order {
         do op keeping {
            .static_item == all_static_regs[idx];
            .direction == direction;
            reg_file != NULL => .reg == all_regs[idx];
         };
      };
   };
};

//----------------------------------------------------------------------
// Checks the reset value of all registers. If reg_list is specified,
// checks only that list. The reg_list must be a list of "e model registers" -
// reg instances that were added to a register file, not a sequence of local
// registers.
// If reg_list is empty (not specified), checks all registers in the 
// address map.
//----------------------------------------------------------------------
extend vr_ad_sequence_kind: [ CHECK_RESET_VALUES ];
extend CHECK_RESET_VALUES vr_ad_sequence {  
   reg_list : list of vr_ad_reg;
       keep soft reg_list.size() == 0;
   body() @driver.clock is also {
      if reg_list is empty {
         reg_list = driver.addr_map.get_all_regs();
      };
      for each (r) in reg_list {
         // Reset the e model register
         r.reset();

         do op keeping {
            .static_item == r;
            .direction == READ;
         };
         // note: following check is being removed from the code.
         // a monitor should call compare_and_update() when recognizing 
         // activity, and this method will compare the values
         //check that op.reg.read_reg_val() == r.read_reg_val() 
         //  else dut_error("VR_AD02: Read: ",op.reg.read_reg_val(),
         //   " but should be: ",r.read_reg_val()," (Reset-Value)");
      };
   };
};

//----------------------------------------------------------------------
// Checks the READ after WRITE of all registers. If reg_list is specified
// checks only that list. The reg_list must be a list of "e model registers" -
// reg instances that were added to a register file, not a sequence of local
// registers.
// If reg_list is empty (not specified), checks all registers in the 
// address map.
//----------------------------------------------------------------------
extend vr_ad_sequence_kind: [ CHECK_REGS_ACCESS ];
extend CHECK_REGS_ACCESS vr_ad_sequence {  
   reg_list : list of vr_ad_reg;
       keep soft reg_list.size() == 0;
   body() @driver.clock is {
      if reg_list is empty {
         reg_list = driver.addr_map.get_all_regs();
      };
      for each (r) in reg_list {
         do op keeping {
            .static_item == r;
            .direction == WRITE;
         };
         do op keeping {
            .static_item == r;
            .direction == READ;
         };
         // note: following check is being removed from the code.
         // a monitor should call compare_and_update() when recognizing 
         // activity, and this method will compare the values
         //check that r.read_reg_val() == op.reg.read_reg_val()
         //  else dut_error("VR_AD03: Read: ",op.reg.read_reg_val(),
         //   " but should be: ",r.read_reg_val());
      };
   };
};
'>
