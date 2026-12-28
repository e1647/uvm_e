~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_regs.e

Title       : Registers + AHB eVC, Register declarations.

Description : This file contains register and register file definitions.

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

// Declare EX_REG_FILE with 256 bytes 
extend vr_ad_reg_file_kind : [EX_REG_FILE];
extend EX_REG_FILE vr_ad_reg_file {
   // Each address in the register file contains 1 byte
   keep addressing_width_in_bytes == 1;
   keep size == 256;
};

// Declare EX_CFG_A register and add it to the EX_REG_FILE register file.
reg_def EX_CFG_A EX_REG_FILE 0x0 {
   reg_fld f1 : uint(bits:1)  : RW : 0 : cov;
   reg_fld f2 : uint(bits:31) : RW : 0;
};

// Declare EX_CFG_B and EX_CFG_C register types, 
reg_def EX_CFG_B {
   reg_fld f3 : uint(bits:2)  : RW : 0 : cov;
   reg_fld f4 : uint(bits:30) : RW : 0;
};

reg_def EX_CFG_C {
   reg_fld f5 : uint(bits:4)  : RW : 0 : cov;
   reg_fld f6 : uint(bits:28) : RW : 0;
};

// Add multiple instances of EX_CFG_B and EX_CFG_C registers
// to EX_REG_FILE
extend EX_REG_FILE vr_ad_reg_file {
   cfg1_regs[4] : list of EX_CFG_B vr_ad_reg;
   cfg2_regs[4] : list of EX_CFG_C vr_ad_reg;
   
   post_generate() is also {
      for each (reg) in cfg1_regs do {
         add_with_offset(0x20 + index*4, reg);
      };
      for each (reg) in cfg2_regs do {
         add_with_offset(0x40 + index*4, reg);
      };
      
      // Reset the register file
      reset();
   };
};

// Instantiate the register file inside the SLAVE_DUT agent and
// add it to the local address map.
// The whole address space of the SLAVE_DUT is:  0..1400
// The register file is located at:              0..255
extend SLAVE_DUT vr_ahb_slave {
   cfg_reg_file   : EX_REG_FILE vr_ad_reg_file;
   
   connect_pointers() is also {
      lmap.add_with_offset(0,cfg_reg_file);
   };
};
'>
