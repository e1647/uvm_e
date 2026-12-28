~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_tf_mult_regs.e

Title       : Multiple registers example

Created     : 2015

Description : 
              A variation of vr_ad_mult_regs.e, 
              with RSD defined as Testflow Sequencers
  
              Example of defining multiple registers of the same type
              and accessing them

              Defining the RSD as using Testflow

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

   In this test we create 3 instances of the MULT_REGS_FILE register file.
   The register files will be located at addresses 0x100, 0x200, and 0x300
   of the address map. 
   
   Register file MULT_REGS_FILE contains the following registers:
   ----------------------------------------------------------------
   |   fld1        |   fld2        |   fld3        |   fld4        | 0
   |   31:24       |   23:16       |   15:8        |   7:0         | VR_AD_R1
   ----------------------------------------------------------------
   |   fld5                        |   fld6                        | 4
   |   31:16                       |   15:0                        | VR_AD_R2
   ----------------------------------------------------------------
   |   fld5                        |   fld6                        | 8
   |   31:16                       |   15:0                        | VR_AD_R2
   ----------------------------------------------------------------
   |   fld5                        |   fld6                        | 12
   |   31:16                       |   15:0                        | VR_AD_R2
   ----------------------------------------------------------------
   |   fld5                        |   fld6                        | 16
   |   31:16                       |   15:0                        | VR_AD_R2
   ----------------------------------------------------------------

<'
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad_cbus_config;

extend vr_ad_reg_file_kind : [MULT_REGS_FILE];

// R1 - Register definition
reg_def VR_AD_R1 MULT_REGS_FILE 32'h00000000 { 
   reg_fld fld1    : byte              : RW : 0;
   reg_fld fld2    : byte              : R  : 1;
   reg_fld fld3    : byte              : RW : 0;
   reg_fld fld4    : byte              : RW : 0;
};
// R2 - Register definition
reg_def VR_AD_R2 { 
   reg_fld fld5    : uint(bits:16)     : RW : 0;
   reg_fld fld6    : uint(bits:16)     : R  : 0;
};

extend MULT_REGS_FILE vr_ad_reg_file {
   keep size == 0x100;
   %r2_list[4] : list of VR_AD_R2 vr_ad_reg;
   post_generate() is also {
      for each (reg) in r2_list {
         add_with_offset(4+index*4,reg);
         reg.set_short_name(append("r2_regs[",index,"]"));
      };
   };
};

extend ex_c_bus_env {
   // There are 3 instances of the register file
   reg_file1 : MULT_REGS_FILE vr_ad_reg_file;
   reg_file2 : MULT_REGS_FILE vr_ad_reg_file;
   reg_file3 : MULT_REGS_FILE vr_ad_reg_file;
     
   post_generate() is also {
      // Add the reg-files to the address map
      addr_map.add_with_offset(0x100,reg_file1);
      addr_map.add_with_offset(0x200,reg_file2);
      addr_map.add_with_offset(0x300,reg_file3);
      addr_map.reset();
   };
};

// Scenario, run over several phases

extend MAIN RESET vr_ad_sequence {
   !r1 : VR_AD_R1 vr_ad_reg;
   body() @driver.clock is only {
      // VR_AD_R1 has a unique name inside MULT_REGS_FILE but
      // there are 3 instances of MULT_REGS_FILE in the address map.
      // static_item will point to the specific register file instance.
      // We collect the MULT_REGS_FILE instances by get_reg_files_by_kind().
      var static_files : list of vr_ad_reg_file = 
        driver.addr_map.get_reg_files_by_kind(MULT_REGS_FILE);
      for each (rfile) in static_files {
         write_reg {.static_item == rfile} r1 {
            .fld1 == 0xaa;.fld3 == 0xcc;.fld4 == 0xdd
         };
      };
   };
};

extend MAIN MAIN_TEST vr_ad_sequence {
   !r2 : VR_AD_R2 vr_ad_reg;
    
   body() @driver.clock is only {
      
      var static_regs   : list of vr_ad_reg;
       var static_files : list of vr_ad_reg_file = 
        driver.addr_map.get_reg_files_by_kind(MULT_REGS_FILE);

      // VR_AD_R2 is not unique in the MULT_REGS_FILE.
      // static_item will point to the exact register instance.
      // We collect the registers by register_file.get_regs_by_kind().
      for each (rfile) in static_files {
         static_regs = rfile.get_regs_by_kind(VR_AD_R2);
         for each (reg) in static_regs {
            write_reg {.static_item == reg} r2 val 0xbbbbbbbb;
         };
      };
   };
};

extend MAIN POST_TEST vr_ad_sequence {
   
   body() @driver.clock is only {
       
      // Now, we read all registers of reg_file1. We use the regular "do op" 
      // syntax instead of the "read_reg" macro, because in this case it is 
      // more convenient.
      var reg_file1 : vr_ad_reg_file = 
        driver.addr_map.get_reg_file_by_address(0x100);
      for each (reg) in reg_file1.get_all_regs() {
         do op keeping {
            .reg.kind == reg.kind;
            .static_item == reg;
            .direction == READ;
         };
      };
   };
};



----------------------------------------------------------------------
// cbus extension of sequence.write() and sequence.read()
extend ex_c_bus_sequence {
    -- Do a c_bus write
    write(address: int, data: int) @driver.clock is only {
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
       driver.get_enclosing_unit(ex_c_bus_env).addr_map.update(address,%{data},{});
    };
    
    -- Do a c_bus read
    read(address: int): int @driver.clock is only {
       do read_op keeping {.address == address};
       return  driver.get_enclosing_unit(ex_c_bus_env).addr_map.fetch(address,4)[:];
    };
};


extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
