~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mult_module_evc.e

Title       : Registers in Module eVC 

Description : This file demonstrate modeling of register files in 
              multiple instances of a module eVC:
 
   <======================== BUS =====================>
          |                 |                 |
   +--------------+  +--------------+  +--------------+  
   |  Module eVC  |  |  Module eVC  |  |  Module eVC  |  
   |     ME1      |  |     ME2      |  |      ME3     |  
   | +----------+ |  | +----------+ |  | +----------+ |  
   | | Reg-File | |  | | Reg-File | |  | | Reg-File | |  
   | +----------+ |  | +----------+ |  | +----------+ |  
   +--------------+  +--------------+  +--------------+  
   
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

// Registers definition
reg_def  EX_R1 EX_FILE 0 {
   reg_fld data1       : uint(bits:4);    // [7: 4]
   reg_fld data0       : uint(bits:4);    // [3: 0]
   set_static_info() is also {
      set_backdoor_path("EX_R1");
   };
};

reg_def  EX_R2 EX_FILE 1 {
   reg_fld data2       : uint(bits:8);    // [7:0]
   set_static_info() is also {
      set_backdoor_path("EX_R2");
   };
};

reg_def  EX_R3 EX_FILE 2 {
   reg_fld data3       : uint(bits:8);    // [7:0]
   set_static_info() is also {
      set_backdoor_path("EX_R3");
   };
};

extend vr_ad_reg_file_kind : [ EX_FILE ]; 
extend EX_FILE vr_ad_reg_file {
   keep size == 16;
};

// The module eVC, contains the 3 register files.
// (In addition to the rest of the module eVC stuff)
type module_env_name_t : [ME1, ME2, ME3];
unit module_env like any_env {
   name : module_env_name_t;
   reg_file  : EX_FILE vr_ad_reg_file;
};

unit top_env {
   module1 : module_env is instance;
       keep soft module1.name == ME1;
   module2 : module_env is instance;
       keep soft module2.name == ME2;
   module3 : module_env is instance;
       keep soft module3.name == ME3;
   
   addr_map : vr_ad_map;
   rsd      : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
   
   // Map the register files in the address maps
   post_generate() is also {
      addr_map.add_with_offset(0x0,  module1.reg_file);
      addr_map.add_with_offset(0x10, module2.reg_file);
      addr_map.add_with_offset(0x20, module3.reg_file);
   };
};

extend sys {
   top_env : top_env is instance;
};


//----------------------------------------------------------------------
// Coverage enhancments
type vr_ad_module_name_t : [NONE, ME1, ME2, ME3];

// Add module names to the register file and the registers
extend vr_ad_reg {
   !module_name : vr_ad_module_name_t;
};

extend vr_ad_reg_file {
   module_name : vr_ad_module_name_t;
   post_generate() is also {
      for each (reg) in get_all_regs() {
         reg.module_name = module_name;
      };
   };
};

// propagate the module name to the register file and the registers
extend module_env {
   keep reg_file.module_name == name.as_a(string).as_a(vr_ad_module_name_t);
};

extend vr_ad_reg {
   cover reg_access is also {
      item module_name : vr_ad_module_name_t = module_name;
      cross kind, direction, module_name using ignore = module_name == NONE;
      cross direction, module_name using ignore = module_name == NONE;
   };
};


//----------------------------------------------------------------------
// Test
extend MAIN vr_ad_sequence {
   keep backdoor;
   keep count == 100;
   keep prevent_test_done;
};

// 
extend vr_ad_sequence_driver {
   keep bd_read_from_addr_map;
};
'>
