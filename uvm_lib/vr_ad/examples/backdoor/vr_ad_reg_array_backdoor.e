 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_array_backdoor.e

Title       : Register Array Access

Created     : 2003

Description : The registers in this example are defined in an array as follows:
   
   63                              32                             0
   ----------------------------------------------------------------
   |    Register #2                |     Register #1               |
   |                               |                               |
   ----------------------------------------------------------------
   |    Register #4                |     Register #3               |
   |                               |                               |
   ----------------------------------------------------------------
   HDL:
     reg [63:0] regs [3:0];
   Registers backdoor path is:
     Reg #1: regs[0][31:0]
     Reg #2: regs[0][63:32]
     Reg #3: regs[1][31:0]
     Reg #4: regs[1][63:32]
   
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
-- define VR_AD_DATA_WIDTH 64;
import vr_ad/e/vr_ad_top;

// Verilog variable
verilog variable '~/vr_ad_top/regs[3:0][63:0]'; 

// EX_REG
reg_def EX_REG { 
   reg_fld enable     : bool;
   reg_fld cmd        : uint(bits:31);
};

extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   regs[4] : list of EX_REG vr_ad_reg;
   keep size == 256;
   keep addressing_width_in_bytes == 4;
   post_generate() is also {
      for each (p) in regs {
         // Add the register
         add_with_offset(index*4, p);
         
         // Set the backdoor path
         // In the simple case a single register is located in the memory line:
         //   p.set_backdoor_path("vr_ad_top.regs[",index,"]");
         // But here 2 registers are located in the memory line.
         
         // Although it is not possible to access a slice of a memory line,
         // for example:  'regs[2][31:0]'
         // The set_backdoor_path() method can get such a path and it will
         // be translated to the appropriated set of actions.
         // For example, backdoor writing will be done by:
         // 1. Reading the entire memory line
         // 2. Updating the relevant bits
         // 3. Writing the entire memory line back
         p.set_backdoor_path(
          append("vr_ad_top.regs[",index/2,"]",index %2 == 0 ? 
         "[31:0]" : "[63:32]"));
     };
   };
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
   !ex_reg : EX_REG vr_ad_reg;
   keep soft prevent_test_done;
   body() @driver.clock is only {
      write_reg {.backdoor;.address == 0x0000004} ex_reg {
         .enable == FALSE;.cmd == 0xb
      };
      message(LOW,"Wrote: ",ex_reg, ", value: ",ex_reg.read_reg_val());
      wait cycle;
      
      read_reg {.backdoor;.address == 0x0000004} ex_reg;
      message(LOW,"Read: ",ex_reg, ", value: ",ex_reg.read_reg_val());
      check that ex_reg.cmd == 0xb;
      
      write_reg {.backdoor;.address == 0x0000008} ex_reg {
         .enable == FALSE;.cmd == 0xc
      };
      message(LOW,"Wrote: ",ex_reg, ", value: ",ex_reg.read_reg_val());
      wait cycle;
      
      read_reg {.backdoor;.address == 0x0000008} ex_reg;
      message(LOW,"Read: ",ex_reg, ", value: ",ex_reg.read_reg_val());
      check that ex_reg.cmd == 0xc;
      
      write_reg {.backdoor;.address == 0x000000c} ex_reg {
         .enable == FALSE;.cmd == 0xd
      };
      message(LOW,"Wrote: ",ex_reg, ", value: ",ex_reg.read_reg_val());
      wait cycle;
      
      read_reg {.backdoor;.address == 0x000000c} ex_reg;
      check that ex_reg.cmd == 0xd;
      message(LOW,"Read: ",ex_reg, ", value: ",ex_reg.read_reg_val());
   };
};

'>
