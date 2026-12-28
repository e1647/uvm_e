~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_tf_side_effects.e

Title       : Register access side effects example

Modified    : 2015, making the RSD a Testflow sequencer

Description :  A variation of vr_ad_side_effects.e, 
               with RSD defined as Testflow Sequencers
  
  
              Modeling register side effects

              Defining the RSD as using Testflow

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

   In this test, SIDE_EFFECT_FILE register file has the following registers.
   Register VR_AD_R2 is cleared each time the "clear_r2" field of VR_AD_R1
   is set to 1.
   ----------------------------------------------------------------
   |   clear_r2    |   fld2        |   fld3        |   fld4        | 16
   |   31:24       |   23:16       |   15:8        |   7:0         | VR_AD_R1
   ----------------------------------------------------------------
   |   fld5                        |   fld6                        | 32
   |   31:16                       |   15:0                        | VR_AD_R2
   ----------------------------------------------------------------

<'
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad_cbus_config;

// SIDE_EFFECT_FILE - register file
extend vr_ad_reg_file_kind : [SIDE_EFFECT_FILE];
extend SIDE_EFFECT_FILE vr_ad_reg_file {
   keep size == 0x100;
};

// R1 - Register definition
reg_def VR_AD_R1 SIDE_EFFECT_FILE 32'h00000010 { 
   reg_fld clear_r2 : byte              : RW : 0;
   reg_fld fld2     : byte              : RW : 0;
   reg_fld fld3     : byte              : RW : 0;
   reg_fld fld4     : byte              : RW : 0;
};

// R2 - Register definition
reg_def VR_AD_R2 SIDE_EFFECT_FILE 32'h00000020 { 
   reg_fld fld5    : uint(bits:16)     : RW : 0;
   reg_fld fld6    : uint(bits:16)     : RW : 0;
};

//------------------------------------------------------------
// Side effects:
// 
// - post_access() hook is extended to implement the side effects.
// - There is no direct access from VR_AD_R1 to VR_AD_R2. Therefore,
//   we must first locate the parent register file (using the
//   get_parents() method) and then access VR_AD_R2 from it.
//------------------------------------------------------------
extend VR_AD_R1 vr_ad_reg {
   post_access(direction : vr_ad_rw_t) is {
      if clear_r2 == 0x1 {
         var my_reg_file : SIDE_EFFECT_FILE vr_ad_reg_file = 
             get_parents()[0].as_a(SIDE_EFFECT_FILE vr_ad_reg_file);
         // The parameters of write_reg_raw() are: bit offset, data and mask
         my_reg_file.vr_ad_r2.write_reg_raw(0,0x0,0xffffffff);
      };
   };
};

extend ex_c_bus_env {
   // register file instance
   reg_file1 : SIDE_EFFECT_FILE vr_ad_reg_file;
     
   post_generate() is also {
      // Add the reg-files to the address map
      addr_map.add_with_offset(0x100,reg_file1);
      addr_map.reset();
   };
};

// MAIN sequence 
// for sake of example - run in multiple phases

extend MAIN INIT_DUT vr_ad_sequence {
   !r2 : VR_AD_R2 vr_ad_reg;
 
   body() @driver.clock is only {
      write_reg r2 val 0xffffffff;
   };
};
extend MAIN INIT_LINK vr_ad_sequence {
   !r1 : VR_AD_R1 vr_ad_reg;
 
   body() @driver.clock is only {
      write_reg r1 {.clear_r2 == 1};
   };
};
extend MAIN MAIN_TEST vr_ad_sequence {
   !r2 : VR_AD_R2 vr_ad_reg;
 
   body() @driver.clock is only {
      read_reg r2;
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
