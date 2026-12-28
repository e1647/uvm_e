~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_tf_indirect_access.e

Title       : Indirect register access example.

Created     : 2015
  
Description : A variation of vr_ad_indirect_access.e, 
              with RSD defined as Testflow Sequencers
   
            In this example the indirection scheme is:
   o Indirect write to an unmapped register:
        1. Write the address to the MAP_ADDR register
        2. Write the data to the MAP_DATA register
   o Indirect read from an unmapped register:
        1. Write the address to the MAP_ADDR register
        2. Read the data from the MAP_ADDR register
   
   To support indirection:
   
   1. Create the sequence ACTIVE_XCORE (subtype of INDIRECT vr_ad_sequence)
   The body() of this sequence implements the indirection scheme. i.e. 
   accessing unmapped register: 
            write_reg tx_mode; 
   This will activate the ACTIVE_XCORE sequence, performing indirect access:
            write_reg addr_reg {...};
            write_reg data_reg {...};
   The reg field of the sequence contains the unmapped register to be accessed.
   
   2. Implement the indirect_access() method of the unmapped register-file. 
   Each time MAP_DATA register is accessed, XCORE (the unmapped) reg-file is 
   notified and its indirect_access() method is called. In indirect_access()
   we update the relevant register according to the value of MAP_ADDR and the
   operation direction (READ / WRITE).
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

extend XCORE vr_ad_reg_file {
   keep size == 256;
};
//------------------------------------------------------------
// Declaration of the access registers in the mapped register-file:
extend vr_ad_reg_file_kind : [MAP_REGS];
extend MAP_REGS vr_ad_reg_file {
   keep size == 8;
};

// data register
reg_def VR_AD_MAP_DATA  MAP_REGS  32'h00000000 { 
   reg_fld data       : uint(bits:32) : RW : 0;
        
};
// address register
reg_def VR_AD_MAP_ADDR  MAP_REGS 32'h00000004  {
   reg_fld addr       : uint(bits:32) : RW : 0;
};
//------------------------------------------------------------

// Reset the register file of the e model.
// It must be cleared before any indirect access
extend MAP_REGS vr_ad_reg_file {
   post_generate() is also {
      reset();
   };
};

//------------------------------------------------------------
// The unmapped (indirect) register-file:
extend XCORE vr_ad_reg_file {
   !mapped_addr : VR_AD_MAP_ADDR vr_ad_reg;
   !mapped_data : VR_AD_MAP_DATA vr_ad_reg;
   // indirect_access()
   // On WRITE operation - update the relevant unmapped register.
   // On READ  operation - update the (mapped) VR_AD_MAP_DATA register.
   indirect_access( direction : vr_ad_rw_t, ad_item : vr_ad_base) is {
      if ad_item is a VR_AD_MAP_DATA vr_ad_reg {
         if direction == WRITE  {
            // Update The unmapped register-file
            update(mapped_addr.addr, pack(packing.high,mapped_data.data), {});
         } else  { // READ
            // Update the mapped data register with data from the 
            // unmapped reg-file
            mapped_data.data = fetch(mapped_addr.addr,1)[:];
         };
      };
   };
};

//------------------------------------------------------------
// Adding the register files in ex_c_bus_env

extend ex_c_bus_env {
   unmapped_reg_file : XCORE vr_ad_reg_file;  // Unmapped reg_file
   mapped_reg_file : MAP_REGS vr_ad_reg_file; // Mapped reg_file
   
   post_generate() is also {   
      // Add the mapped reg-file to the address map
      addr_map.add_with_offset(0x0,mapped_reg_file);
       // Add the unmapped reg-file to the address map
      addr_map.add_unmapped_item(unmapped_reg_file);
      
      // Update the pointers in the indirect reg-file to the mapped registers
      unmapped_reg_file.mapped_addr =  mapped_reg_file.vr_ad_map_addr;
      unmapped_reg_file.mapped_data =  mapped_reg_file.vr_ad_map_data;
      
      // Connect the the unmapped_reg_file to the (mapped) register -
      // VR_AD_MAP_ADDR. The indirect_access() method of the register file
      // will be called whenever the register is accessed.
      mapped_reg_file.vr_ad_map_data.attach(unmapped_reg_file);
      
      // Declare the name of the INDIRECT sequence.
      unmapped_reg_file.set_indirect_seq_name(ACTIVE_XCORE);
   };
};


// Scenario

extend MAIN RESET vr_ad_sequence {
   !tx_data : VR_AD_TX_DATA vr_ad_reg;
   data : uint(bits:8);
   body() @driver.clock is only {      
      // Indirect register accesses
      write_reg tx_data {.data == data};
      read_reg tx_data; 
      check that tx_data.read_reg_val() == data;
      
   };
};
extend MAIN MAIN_TEST vr_ad_sequence {
   !tx_data : VR_AD_TX_DATA vr_ad_reg;
   data : uint(bits:8);
   body() @driver.clock is only {      
      // Indirect register accesses
      write_reg tx_data {.data == data};
      read_reg tx_data; 
      check that tx_data.read_reg_val() == data;
      
   };
};


// Indirect register sequences.
// INDIRECT is another predefined subtype of vr_ad_sequence.
// We extend the ACTIVE_XCORE INDIRECT vr_ad_sequence and implement
// the indirection scheme in its body():
extend vr_ad_sequence_kind : [ACTIVE_XCORE];
extend ACTIVE_XCORE INDIRECT vr_ad_sequence {
   !map_addr : VR_AD_MAP_ADDR vr_ad_reg;
   !map_data : VR_AD_MAP_DATA vr_ad_reg;
   body() @driver.clock is only {
      if direction == WRITE {
         write_reg map_addr {.addr == reg.get_indirect_addr(driver.addr_map)};
         write_reg map_data {.data == reg.read_reg_val()}; 
      } else {
         write_reg map_addr {.addr == reg.get_indirect_addr(driver.addr_map)};
         read_reg map_data;
         // Important: Update the returned register
         reg.write_reg_rawval(map_data.read_reg_val());
      };
   };
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
