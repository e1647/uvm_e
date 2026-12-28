/*-------------------------------------------------------------------------  
File name   : vr_ad_broadcast.e 
Title       : Register Broadcast
Project     : vr_ad examples
Created     : 2012
Description : Example of implementing broadcast in registers.
            :
            :  Showing variants of broadcast - 
            :    broadcasting fields as well as the whole register,
            :    broadcasting at same cycles or after a delay 
            :
            : Broadcast implementation:
            :
            :   - Define the target register as attached to the  
            :     broadcasting register
            :   - Implement the indirect_access of the target registers
            :
            : 
            : 
            : The requirements implemented in the sample env:
            :
            : The environment contains two register files -
            :    XCORE vr_ad_reg_file
            :    ACTIVE_XBUS vr_ad_reg_file
            :
            : Registers propagation rules:
            :
            : 1) When writing to register VR_AD_RX_DATA in XCORE 
            :    vr_ad_reg_file, propagate the value to the
            :    VR_AD_XBUS_DATA register in ACTIVE_XBUS vr_ad_reg_file.
            : 2) When writing to register VR_AD_RX_MODE in XCORE 
            :    vr_ad_reg_file, after delay of 10 cycles, propagate 
            :    the value to the first in the list of VR_AD_XBUS_ADDR
            :    registers in ACTIVE_XBUS.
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
import vr_ad_cbus_config;

// Environment contains the two register files 
// (reg files defined in vr_ad_reg_def_example.e
extend ex_c_bus_env {
    xcore_regs  : XCORE vr_ad_reg_file;
    xbus_regs   : ACTIVE_XBUS vr_ad_reg_file;
    connect_pointers() is also {   
        // Add the mapped reg-file to the address map
        addr_map.add_with_offset(0x0,   xcore_regs);
        addr_map.add_with_offset(0x512, xbus_regs);
    };
};

// Attaching the target register file to the broadcasted regiter
extend ex_c_bus_env {
    connect_pointers() is also {
        xcore_regs.vr_ad_rx_data.attach(xbus_regs);
    };
};

// Implement the broadcast:
//  When writing to register VR_AD_RX_DATA in XCORE vr_ad_reg_file,
//  propagate the value to the VR_AD_XBUS_DATA register in ACTIVE_XBUS.

extend ACTIVE_XBUS vr_ad_reg_file {
    indirect_access( direction : vr_ad_rw_t, ad_item : vr_ad_base) is {
        if ad_item is a VR_AD_RX_DATA vr_ad_reg (d) {
            vr_ad_xbus_data.write_reg_val(d.get_cur_value());
        };
    };
};

// Implement the broadcast:
//  When writing to VR_AD_RX_DATA in XCORE vr_ad_reg_file,
//  after delay of 10 cycles, propagate the value to the first
//  in the list of VR_AD_XBUS_ADDR registers in ACTIVE_XBUS.

extend ACTIVE_XBUS vr_ad_reg_file {
    
    indirect_access( direction : vr_ad_rw_t, ad_item : vr_ad_base) is also {
        if ad_item is a VR_AD_RX_DATA vr_ad_reg (d) {
            start my_update_after_delay(d.get_cur_value());
        };
    };
    
    my_update_after_delay(value : uint ) @sys.any is {
        wait [10] * cycle;
        vr_ad_xbus_addr_regs[0].addr = value;
   };

};

'>
Small scneario demonstrating the broadcast

<'
extend MAIN vr_ad_sequence {   
    !broadcasted_reg : VR_AD_RX_DATA vr_ad_reg;
    
    body() @driver.clock is only {
        driver.raise_objection(TEST_DONE);
        
        write_reg broadcasted_reg {.data == 0x45; };

        check that driver.addr_map.reg_file_list[0].
          as_a(XCORE vr_ad_reg_file).vr_ad_rx_data.data == 0x45;
        check that driver.addr_map.reg_file_list[1].as_a(ACTIVE_XBUS vr_ad_reg_file).
          vr_ad_xbus_data.data == 0x45;
        
        out("\n Wrote 0x45 to VR_AD_RX_DATA in XCORE reg file");
        
        out("\n VR_AD_RX_DATA.data is ",
            driver.addr_map.reg_file_list[0].as_a(XCORE vr_ad_reg_file).
              vr_ad_rx_data.data  );
        
        out("\n VR_AD_XBUS_DATA expected to have same value, and is ",
            driver.addr_map.reg_file_list[1].as_a(ACTIVE_XBUS vr_ad_reg_file).
              vr_ad_xbus_data.data);

        wait [11] * cycle;
        
        out("\n The first VR_AD_XBUS_ADDR expected to have same value, and is ",
            driver.addr_map.reg_file_list[1].as_a(ACTIVE_XBUS vr_ad_reg_file).
              vr_ad_xbus_addr_regs[0].addr, "\n");

        driver.drop_objection(TEST_DONE);
    };
};
'>

<'
extend sys {

    setup() is also {
        -- Print in hexadecimal by default
        set_config(print, radix, hex);
    };
    
}; -- extend sys
'>
