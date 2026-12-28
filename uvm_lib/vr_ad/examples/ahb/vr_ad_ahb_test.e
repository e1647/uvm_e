~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_regs.e

Title       : Registers + AHB eVC, test example.

Description : The register file of the SLAVE_DUT contains two lists of 4 
              registers each. This example shows how to access a specific 
              instance in the list.
              The test scenario writes to the first and the second registers
              in the list and than reads them back and checks the value.

Notes       :
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2012 Cadence Design Systems, Inc.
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
import vr_ad_ahb_config; 
import vr_ad_ahb_regs;

// Don't generate ahb sequences
extend MAIN vr_ahb_master_seq {
   keep count==0;
};

// The test
extend MAIN vr_ad_sequence { 
   !reg_config_A : EX_CFG_A vr_ad_reg; 
   !reg_config_B : EX_CFG_B vr_ad_reg; 
   keep soft not blocking_access;
   body() @driver.clock is only { 
      
      var regs : list of vr_ad_reg = 
        driver.addr_map.get_regs_by_kind(EX_CFG_B);
      
      write_reg reg_config_A;
      
      // Write to the first register instance in cfg1_regs list
      write_reg {.static_item == regs[0]} reg_config_B {
         .f3 == 0;.f4 == 1
      };
      
      // Write to the second register instance in cfg1_regs list
      write_reg {.static_item == regs[1]} reg_config_B {
         .f3 == 2;.f4 == 3
      };
      
      // Read from the first register instance in cfg1_regs list
      read_reg {.static_item == regs[0]} reg_config_B; 
      sync @op.ended;
      
      // Check the value
      check that reg_config_B.f4 == 1;
      
      // Read from the second register instance in cfg1_regs list
      read_reg {.static_item == regs[1]} reg_config_B; 
      sync  @op.ended;
      
      // Check the value
      check that reg_config_B.f4 == 3;
   }; 
};

// For simplicity, make response ONLY_OKAY
extend vr_ahb_slave_driven_burst_response {
   keep kind == ONLY_OKAY;
};

// MAIN register sequence will handle stop condition, 
extend SLAVE_DUT vr_ahb_env {
   keep stop_condition == NONE;
};

extend sys {
   setup() is also {
      specman("trace seq log");
   };
};
'>
