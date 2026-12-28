~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_module_evc_regs.e

Title       : Registers in Module eVC 

Description : This file demonstrates how to build the register model of 
   a module eVC. Our module can be accessed from 2 buses as follows:
   
                    Module eVC
                   -------------
       cbus 1      |   Reg1     |     cbus 2
   ----------------|   Reg2     |---------------
   ----------------|   Reg3     |---------------
                   |            |
                   -------------
   
   The registers are mapped to different offsets in each bus and even the 
   address increment between the registers is different.
   
   To model that we use 3 register files:
   1. EX_FILE   - Contains only the register instances without their offsets
   2. MAP1_FILE - Contains an EX_FILE instance and maps its registers to the
                  appropriate offsets in cbus1 address map.
   3. MAP2_FILE - Contains an EX_FILE instance and maps its registers to the
                  appropriate offsets in cbus2 address map.
   
   Each bus (cbus_env) has its own address map and RSD.
   This test defines a virtual sequence driver that controls the 2 RSDs,
   it writes to all registers through cbus1 and read them through cbus2.
   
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
import vr_ad/e/vr_ad_top;
import vr_ad/examples/vr_ad_cbus_config;

// Registers definition
reg_def  EX_R1  {
   reg_fld data1       : uint(bits:4);    // [7: 4]
   reg_fld data0       : uint(bits:4);    // [3: 0]
};

reg_def  EX_R2  {
   reg_fld data2       : uint(bits:8);    // [7:0]
};

reg_def  EX_R3 {
   reg_fld data3       : uint(bits:8);    // [7:0]
};

// EX_FILE register file, contains only the registers instances without 
// mapping them
extend vr_ad_reg_file_kind : [ EX_FILE ]; 
extend EX_FILE vr_ad_reg_file {
   %r1 : EX_R1 vr_ad_reg;
   %r2 : EX_R2 vr_ad_reg;
   %r3 : EX_R3 vr_ad_reg; 
};

// MAP1_FILE register file, contains EX_FILE instance and maps its registers
// to the MAP1 address map
extend vr_ad_reg_file_kind : [ MAP1_FILE ]; 
extend MAP1_FILE vr_ad_reg_file {
   keep size == 1000;
   reg_file : EX_FILE vr_ad_reg_file;
   post_generate() is also {
      add_with_offset(0x0,reg_file.r1);
      add_with_offset(0x1,reg_file.r2);
      add_with_offset(0x2,reg_file.r3);
   };
};

// MAP2_FILE register file, contains EX_FILE instance and maps its registers
// to the MAP2 address map
extend vr_ad_reg_file_kind : [ MAP2_FILE ]; 
extend MAP2_FILE vr_ad_reg_file {
   keep size == 1000;
   reg_file : EX_FILE vr_ad_reg_file;
   post_generate() is also {
      add_with_offset(0x0,reg_file.r1);
      add_with_offset(0x10,reg_file.r2);
      add_with_offset(0x20,reg_file.r3);
   };
};

// The module eVC, contains the 3 register files.
// (In addition to the rest of the module eVC stuff)
unit module_env like any_env {
   reg_file  : EX_FILE vr_ad_reg_file;
   map1_file : MAP1_FILE vr_ad_reg_file;
       keep map1_file.reg_file == reg_file;
   map2_file : MAP2_FILE vr_ad_reg_file;
       keep map2_file.reg_file == reg_file;
};

extend sys {
   module1 : module_env is instance;
   // cbus_env: ex_c_bus_env is instance;-- Already added in vr_ad_cbus_config.e
   cbus_env2: ex_c_bus_env is instance;
   
   // Virtual sequence to control the 2 RSDs
   virtual_reg_driver : virtual_reg_driver is instance;
       keep virtual_reg_driver.rsd1 == cbus_env.reg_driver;
       keep virtual_reg_driver.rsd2 == cbus_env2.reg_driver;
   
   // Map the register files in the address maps
   post_generate() is also {
      cbus_env.addr_map.add_with_offset(0x100,module1.map1_file);
      cbus_env2.addr_map.add_with_offset(0x200,module1.map2_file);
   };
};


// Define a virtual sequence driver
sequence virtual_reg_seq using 
    created_driver = virtual_reg_driver;

extend virtual_reg_driver { 
   rsd1 : vr_ad_sequence_driver;
   rsd2 : vr_ad_sequence_driver;
   get_sub_drivers() : list of any_sequence_driver is only {
      return {rsd1;rsd2};
   };
   event clock is only @sys.any; 
}; 


// The test:  Write all registers through cbus1, read them through cbus2
extend MAIN virtual_reg_seq {
   !all_regs : ALL_REGS_IN_FILE vr_ad_sequence;
   body() @driver.clock is only {
      do all_regs keeping {
         .driver == driver.rsd1;
         .direction == WRITE;
         .reg_file_kind == MAP1_FILE;
      };
      do all_regs keeping {
         .driver == driver.rsd2;
         .direction == READ;
         .reg_file_kind == MAP2_FILE;
      };
   };
};

extend MAIN vr_ad_sequence {
   keep count == 0;
};

'>
