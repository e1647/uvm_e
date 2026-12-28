~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_tf_mult_maps_on_bus.e

Title       : Multiple Address Spaces on a Single Bus

Created     : 2015
  
Description : A variation of vr_ad_mult_maps_on_bus.e, 
              with RSD defined as Testflow Sequencers

              Protocols like PCI support multiple address spaces 
              (MEM, IO, CONFIG) on a single bus. 
              This file demonstrates accessing a register from two different
              address spaces (IO and CONFIG) on the same bus.
              This code assumes that at the low level, vr_ad_execute_op()
              knows how to access the IO and CONFIG spaces.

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

<'
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad/e/vr_ad_top;
import vr_ad/examples/vr_ad_cbus_config;

extend EX_FILE vr_ad_reg_file {
   keep size == 0x1000;
   keep addressing_width_in_bytes == 4;
};

extend vr_ad_reg_file_kind : [ EX_FILE ]; 

//new access policy RW in addr_map1, R in addr_map2
extend vr_ad_field_attribute_t : [M1RWM2R];

reg_def  EX_R1   EX_FILE           0x8  {
   reg_fld data1       : uint(bits:4);    // [ 7: 4]
   reg_fld data0       : uint(bits:4);    // [ 3: 0]
};

// EX_R2 has two masks:
// RW - if accessed from addr_map1,
// RO - if accessed from addr_map2:
reg_def  EX_R2   EX_FILE           0x9  {
    reg_fld data2       : uint(bits:8)  : M1RWM2R : 0;    // [23:16]
    reg_fld data1       : uint(bits:8)  : M1RWM2R : 0;    // [15: 8]
    reg_fld data0       : uint(bits:8)  : M1RWM2R : 0;    // [ 7: 0]
};

extend vr_ad_space_kind : [EX_IO, EX_CONFIG1];

extend M1RWM2R'fld_mask vr_ad_reg_field_info {
    get_field_write_data_according_to_policy(read_data:vr_ad_data_t,
                                             ndata:vr_ad_data_t):vr_ad_data_t is {
        var cur_map:vr_ad_group = reg.get_access_path().top();
        if cur_map.get_access_node_offset() >= 0x1000 {
            //addr_map2
            return read_data;
        } else {       
            return ndata;
        };
    };
    
    get_field_read_data_according_to_policy(default_data:vr_ad_data_t,
                                            read_data:vr_ad_data_t):vr_ad_data_t is {
        result = read_data;
    };
};

extend ex_c_bus_env {
   addr_map1 : vr_ad_map;
   addr_map2 : vr_ad_map; 
   reg_file  : EX_FILE vr_ad_reg_file;
   
   post_generate() is also {
      // Two address spaces can be accessed through the bus
      reg_driver.add_space(addr_map1, EX_CONFIG1);
      reg_driver.add_space(addr_map2, EX_IO);
      // EX_FILE register file is mapped on both address maps, with 
      // different offsets.
      addr_map1.add_with_offset(0x00000, reg_file);
      addr_map2.add_with_offset(0x01000, reg_file);
      
      // Reset
      addr_map1.reset();
      addr_map2.reset();
   };
};

extend MAIN HARD_RESET  vr_ad_sequence {
   !r1 : EX_R1 vr_ad_reg;
   !r2 : EX_R2 vr_ad_reg;
   
   // By default, register accesses use the IO space 
   keep soft addr_space == EX_IO;
   
   body() @driver.clock is only {
      write_reg r1 keeping {.data0 == 0};
      write_reg r2 keeping {.data1 == 2};
      // Use the CONFIG1 space for this access
      write_reg {.addr_space == EX_CONFIG1 } r2 val 0xabc;
   };
};

extend MAIN RESET vr_ad_sequence {
   !r2 : EX_R2 vr_ad_reg;
   
   // By default, register accesses use the IO space 
   keep soft addr_space == EX_IO;
   
   body() @driver.clock is only {
      
      //try to write to the RO register 
      write_reg {.addr_space == EX_IO} r2 val 0xcba;
        
      read_reg {.addr_space == EX_CONFIG1 } r2;
      read_reg r2;
   };
};



//----------------------------------------------------------------------
// Fake identification of the target address space from the transaction
extend ex_c_bus_sequence {
    -- Do a c_bus write
    write(address: int, data: int) @driver.clock is also {
       if address >= 0x1000 {
          driver.get_enclosing_unit(ex_c_bus_env).addr_map2.update(address,%{data},{}); 
       } else {
          driver.get_enclosing_unit(ex_c_bus_env).addr_map1.update(address,%{data},{});
       }; 
    };
    -- Do a c_bus read
    read(address: int): int @driver.clock is also {
       if address >= 0x1000 {
          return  driver.get_enclosing_unit(ex_c_bus_env).addr_map2.fetch(address,4)[:];
       } else {
          return  driver.get_enclosing_unit(ex_c_bus_env).addr_map1.fetch(address,4)[:]; 
       };
    };
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
