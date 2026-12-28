 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_split_reg.e

Title       : Register fields with separate hdl path

Created     : 2003

Description : This examples shows how to set the hdl path of a register whose
   fields have separate hdl paths.
   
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
import vr_ad/e/vr_ad_top;



// EX_REG1
reg_def EX_REG1 EX_FILE 0x0 { 
   reg_fld f1     : uint(bits:4);
   reg_fld f2     : uint(bits:4);
   reg_fld f3     : uint(bits:8);
   
   // Set hdl path for each register field
   set_static_info() is also {
      set_field_backdoor_path("f1","~/vr_ad_top/f1");
      set_field_backdoor_path("f2","~/vr_ad_top/f2");
      set_field_backdoor_path("f3","~/vr_ad_top/f3");
   };
};

// EX_REG2
reg_def EX_REG2 EX_FILE 0x1 { 
   reg_fld f4     : uint(bits:4);
   reg_fld f5     : uint(bits:4);
   reg_fld f6     : uint(bits:4);
   
   // Set hdl path for each register field
   set_static_info() is also {
       set_field_backdoor_path("f4","~/vr_ad_top/f4");
       set_field_backdoor_path("f5","~/vr_ad_top/f5");
       set_field_backdoor_path("f6","~/vr_ad_top/f6");
    };
};

extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   keep size == 256;
   keep addressing_width_in_bytes == 2;
};

extend sys {
   c_bus : ex_c_bus_env is instance;
};

unit ex_c_bus_env {
   reg_file : EX_FILE vr_ad_reg_file;
   addr_map : vr_ad_map;
   rsd : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
   
   event clock is rise('~/vr_ad_top/vr_ad_clk')@sim;
   
    connect_pointers() is also {      
      // Add reg file to the address map
      addr_map.add_with_offset(0x0,reg_file);
    };
};

extend MAIN vr_ad_sequence {   
   !r1_write : EX_REG1 vr_ad_reg;
   !r2_write : EX_REG2 vr_ad_reg;
   !r1_read : EX_REG1 vr_ad_reg;
   !r2_read : EX_REG2 vr_ad_reg;
   keep soft prevent_test_done;
   body() @driver.clock is only {
      write_reg {.backdoor} r1_write;
      wait cycle;
      
      read_reg {.backdoor} r1_read;
      message(LOW,"Read: ",r1_read);
      check that r1_read.f1 == r1_write.f1 and 
        r1_read.f2 == r1_write.f2 and 
        r1_read.f3 == r1_write.f3;
      
      write_reg {.backdoor} r2_write;
      wait cycle;
      
      read_reg {.backdoor} r2_read;
      message(LOW,"Read: ",r2_read);
      check that r2_read.f4 == r2_write.f4 and 
        r2_read.f5 == r2_write.f5 and 
        r2_read.f6 == r2_write.f6;
   };
};

'>
