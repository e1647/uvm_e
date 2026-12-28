~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_file_random_access.e

Title       : example of random access sequence

Created     : 2003

Description :  This example uses the sequence - ALL_REGS_IN_FILE.
               ALL_REGS_IN_FILE sequence lets you access an entire register-file.
               All the registers in the register file will be accessed in an ASCENDING,
               DESCENDING or RANDOM order.
               The parameters for the sequence are reg_file_kind, direction
               and order. You can also generate a register file outside the sequence
               and pass it to the reg_file field of the sequence.
              
              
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
import vr_ad/examples/vr_ad_cbus_config;
import vr_ad/examples/vr_ad_reg_sequence_lib;

extend XCORE vr_ad_reg_file {
   keep size == 256;
}; 

extend ex_c_bus_env {
   xcore1 : XCORE vr_ad_reg_file;
   
   connect_pointers() is also {   
      // Add a reg-file to the address map
      addr_map.add_with_offset(0x100,xcore1);
   };
};

extend MAIN vr_ad_sequence {
   !rgf_seq      : ALL_REGS_IN_FILE vr_ad_sequence;
   !chk_access   : CHECK_REGS_ACCESS vr_ad_sequence;
   !chk_reset    : CHECK_RESET_VALUES vr_ad_sequence;
   
   body() @driver.clock is only{
      // Generate a register file with constraint on several registers inside
      var xcore : XCORE vr_ad_reg_file;
      gen xcore keeping {
         .vr_ad_tx_mode.dest == 1;
         .vr_ad_tx_data.data == 0xaa;
      };
      
      // Write the register file in an ASCENDING order
      do rgf_seq keeping {
         .reg_file == xcore;
         .order == ASCENDING;
         .direction == WRITE
      };
      
      // Constrain the reg_file_kind to be XCORE
      // Read the register file in a DESCENDING order
      do rgf_seq keeping {
         .reg_file_kind == XCORE;
         .order == DESCENDING;
         .direction == READ;
      };
       
      // XCORE register file will be generated randomly.
      do rgf_seq keeping {
         .reg_file_kind == XCORE;
         .order == RANDOM;
         .direction == WRITE;
      }; 
      
      // Read the register file in a RANDOM order
      do rgf_seq keeping {
         .reg_file_kind == XCORE;
         .order == RANDOM;
         .direction == READ;
      };
      
      // Check access to all registers
      do chk_access;
      
      // Check that all registers contain reset-values
      // ( Assumes that DUT was reset )
      do chk_reset;
   };
};
'>
