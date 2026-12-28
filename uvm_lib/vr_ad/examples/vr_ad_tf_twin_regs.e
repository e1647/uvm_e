~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_tf_twin_regs.e

Created     : 2015
  
Description : A variation of vr_ad_twin_regs.e, 
              with RSD defined as Testflow Sequencers
  
              Twin register modeling - two registers with the same offset.
              One is accessed only on write and the other only on read.
   
              This example demonstrates how to implement twin registers using 
              the indirect access mechanism:
   
              1. Add the two elements of the register to an unmapped register 
                 file (e.g. TWIN_REGS vr_ad_reg_file)

              2. Add a proxy register 
  
              3. Attach (using attach()) the TWIN_REGS to the proxy register.
                 The proxy register will notify the TWIN_REGS of any access.

              4. Create an ACCESS_TWIN_REG INDIRECT sequence to implement 
                 access of the twin registers through the proxy register.

               XCORE                    TWIN_REGS 
               register file            register file
              +-----------+            +------------------+
              | tx_mode   |            | write_access_reg |  
              +-----------+            +------------------+
              | proxy_reg | -------->  | read_access_reg  |
              +-----------+            +------------------+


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
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad_cbus_config;

// EX_PROXY_REG
// A proxy to the twin registers
reg_def EX_PROXY_REG  XCORE  32'h00000005 { 
   reg_fld data       : uint(bits:32) : RW : 0;
};

// WRITE_ACCESS_REG
// The register being accessed when the twin register address is written
reg_def WRITE_ACCESS_REG { 
   reg_fld write_data       : uint(bits:32) : RW : 0;
};

// READ_ACCESS_REG
// The register being accessed when the twin register address is read
reg_def READ_ACCESS_REG { 
   reg_fld read_data       : uint(bits:32) : RW : 8;
};

// TWIN_REGS register file that contains the twin registers
// This register file is not to be mapped in the memory
extend vr_ad_reg_file_kind : [TWIN_REG];
extend TWIN_REG vr_ad_reg_file {
   %write_access_reg : WRITE_ACCESS_REG vr_ad_reg;
   %read_access_reg  : READ_ACCESS_REG vr_ad_reg;
   
   keep size == 8;
   post_generate() is also {
      add_with_offset(0, write_access_reg);
      add_with_offset(4, read_access_reg);
      reset();
   };
   
    // This method is called whenever the proxy register is acceesed.
    // Implmeneted by user, to update automatically the appropriate
    // twin register 
   indirect_access( direction : vr_ad_rw_t, ad_item : vr_ad_base) is {
      if direction == WRITE {
         write_access_reg.update(0, pack(packing.high, ad_item),{});
      } else {
         ad_item.as_a(vr_ad_reg).write_reg_raw(0,
                                               read_access_reg.read_reg_val(),
                                               ~0);
      };
   };
};


// o Add the XCORE and TWIN_REGS register files to the to ex_c_bus_env
// o Add the unmapped reg-file to the address map
// o Set a notification between the proxy_reg and TWIN_REGS
// o Set the name of the INDIRECT sequence to execute

extend ex_c_bus_env {
    main_reg_file  : XCORE vr_ad_reg_file;
    unmapped_regs  : TWIN_REG vr_ad_reg_file;
    
    keep soft main_reg_file.size == 256;
    
    connect_pointers() is also {
        main_reg_file.ex_proxy_reg.attach(unmapped_regs);
        
        unmapped_regs.set_indirect_seq_name(ACCESS_TWIN_REG);
        
        addr_map.add_with_offset(0, main_reg_file);
        addr_map.add_unmapped_item(unmapped_regs);
    };
};

// Indirect register sequence.
// This sequence is called whenever there is a write_reg or
// read_reg of one of the registers in the twin_regs register file.
// 
// The sequence should read/write the proxy register.

extend vr_ad_sequence_kind : [ACCESS_TWIN_REG];
extend ACCESS_TWIN_REG INDIRECT vr_ad_sequence {
    !proxy_reg : EX_PROXY_REG vr_ad_reg;
    body() @driver.clock is only {
        if direction == WRITE {
            write_reg proxy_reg val reg.read_reg_val();
        } else {
            read_reg proxy_reg;
            reg.write_reg_val(proxy_reg.read_reg_val());
        };
    };
};

// Test example:
// You can now use the write_reg and read_reg macros to access
// the twin registers as follows:

// (for sake of examples - scenairo implemented in multiple phases)

extend MAIN INIT_LINK vr_ad_sequence {
   !write_access_reg : WRITE_ACCESS_REG vr_ad_reg;
  
   body() @driver.clock is only {      
      // Accessing the twin registers - will result with 
      // doing ACCESS_TWIN_REG INDIRECT vr_ad_sequence 
      write_reg write_access_reg keeping {.write_data == 0xaa};
   };
};
extend MAIN MAIN_TEST vr_ad_sequence {
   !read_access_reg  : READ_ACCESS_REG vr_ad_reg;
    
   body() @driver.clock is only {      
      // Accessing the twin registers - will result with 
      // doing ACCESS_TWIN_REG INDIRECT vr_ad_sequence 
      read_reg read_access_reg;
   };
};
extend MAIN FINISH_TEST vr_ad_sequence {
   !proxy_reg        : EX_PROXY_REG vr_ad_reg;
    
   body() @driver.clock is only {      
      // You can also access the proxy register
      write_reg proxy_reg keeping {.data == 0xbb};
      read_reg proxy_reg;
   };
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
