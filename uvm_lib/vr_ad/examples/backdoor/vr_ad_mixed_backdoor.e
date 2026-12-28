~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mixed_backdoor.e

Title       : Backdoor Access of Registers in Mixed Designs

Created     : 2003

Description : 
   
   This example demonstrates accessing registers of a single register file
   (in e) that are implemented (in HDL) in separate modules, some in Verilog
   and some in VHDL. 
   The regular solution of constraining the agent() is not applicable here,
   because all registers are located in the same e struct. Therefore, we
   recommend adding dummy units. Each dummy unit will have the appropriate 
   agent and hdl_path. For example:
       extend sys {
           du1 : dummy_unit is instance;
               keep du1.agent() == "Verilog";
               keep du1.hdl_path() == "~/top/vrlg";
           du2 : dummy_unit is instance;
               keep du2.agent() == "VHDL";
               keep du2.hdl_path() == "~/top";
       };
   The dummy units help Specman Elite to map the HDL hierarchy.
   The register path that starts with "~/top" will be automatically mapped to
   the VHDL agent, and the register path that starts with "~/top/vrlg" will be 
   automatically mapped to the Verilog agent.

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

extend backdoor_auto_update vr_ad_backdoor_path_info {
    post_generate() is also {
        out("me!!!");
    };
};

// Register
reg_def EX_REG { 
   reg_fld enable     : bool;
   reg_fld cmd        : uint(bits:31);
};

// Register file
extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   ex_regs[4] : list of EX_REG vr_ad_reg;
   keep size == 256;
   post_generate() is also {
       for each (p) in ex_regs {
           add_with_offset(index*4, p);
       };
       
       // Implemented in VHDL
       ex_regs[0].set_backdoor_path("~/top/r1");
       ex_regs[1].set_backdoor_path("~/top/r2");
       // Implemented in Verilog
       ex_regs[2].set_backdoor_path("~/top/vrlg/r3");
       ex_regs[3].set_backdoor_path("~/top/vrlg/r4");        
       ex_regs[0].set_backdoor_auto_update(TRUE);
       ex_regs[1].set_backdoor_auto_update(TRUE);
       ex_regs[2].set_backdoor_auto_update(TRUE);
       ex_regs[3]. set_backdoor_auto_update(TRUE);
       
   };
};

// Dummy Unit
unit dummy_unit {  };

extend sys {
   u : ex_c_bus_env is instance;
   
   // Dummy unit for Verilog
   du1 : dummy_unit is instance;
       keep du1.agent() == "Verilog";
       keep du1.hdl_path() == "~/top/vrlg";
   // Dummy unit for VHDL
   du2 : dummy_unit is instance;
       keep du2.agent() == "VHDL";
       keep du2.hdl_path() == "~/top";
   
};

unit ex_c_bus_env {

   addr_map : vr_ad_map;
   rsd : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
   
   reg_file : EX_FILE vr_ad_reg_file;
   
   event clock is rise('~/top/vrlg/clk')@sim;
   
       keep hdl_path() == "~/top/vrlg";
       keep agent() == "Verilog";
   
  
   post_generate() is also {      
      // Add reg file to the address map
      addr_map.add_with_offset(0x1000000,reg_file);
    };
};

extend MAIN vr_ad_sequence {   
   !ex_reg : EX_REG vr_ad_reg;
   body() @driver.clock is only {
      write_reg {.backdoor; .address == 0x1000004} ex_reg {
         .enable == FALSE;.cmd == 0xd
      };
      message(LOW, "Wrote (VHDL): ", ex_reg);
      wait cycle;
      
      read_reg {.backdoor; .address == 0x1000004} ex_reg;
      message(LOW, "Read (VHDL): ", ex_reg);
      check that ex_reg.cmd == 0xd;
      
      write_reg {.backdoor; .address == 0x1000008} ex_reg {
         .enable == FALSE;.cmd == 0xc
      };
      message(LOW, "Wrote (Verilog): ", ex_reg);
      wait cycle;
      
      read_reg {.backdoor; .address == 0x1000008} ex_reg;
      message(LOW, "Read (Verilog): ", ex_reg);
      check that ex_reg.cmd == 0xc;
      
      stop_run();
   };
};
'>
