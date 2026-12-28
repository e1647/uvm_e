~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_unmapped_address.e
            :
Title       : Unmapped Asdress
            :
            : Accessing an unmapped address:
            :   1) Randomly pick an address which is not mapped in the
            :      memory, calling alloc_from_set(), from the set free_addrs
            :   2) Extending vr_ad_execute_op(), for performing required
            :      activities. e,g, - check DUT reaction to access to an 
            :      unmapped address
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
import vr_ad_cbus_config.e;


// Activities upon accessing unmapped address

extend ex_c_bus_driver {

    vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is first {
        if c_bus_env.addr_map.get_node_by_address(op.address) == NULL then {
            // Accessing unmapped address
            // Implement required activity. e.g. - start some temporal
            // check to check DUT reaction
            message(LOW, "Test is ", op.direction == WRITE ? "Writing" : "Reading",
                   " an unmapped address, ", op.address);
        };
    };
};
  

extend ex_c_bus_env {
    run() is also {
        set_config(print, radix, hex);
        specman("set message sys.cbus_env -tag=NORMAL MEDIUM");
        specman("set message sys.cbus_env -tag=VR_AD_MSG FULL");
    };
};

// The environment contains few mapped areas
extend vr_ad_map_kind : [SUB_MAP1, SUB_MAP2];
extend EX_CBUS_MAP vr_ad_map {
   
    mapped_addresses_1 : SUB_MAP1 vr_ad_map;
    mapped_addresses_2 : SUB_MAP2 vr_ad_map;

    keep mapped_addresses_1.size == 0x100;
    keep mapped_addresses_2.size == 0x1000;
    
    post_generate() is also {    
        // Define two mapped segments
        add_with_offset(0x100,   mapped_addresses_1);
        add_with_offset(0x1000, mapped_addresses_2);
    };
};

extend MAIN vr_ad_sequence {
    !mapped_region : vr_ad_set;
    !unmapped_region : vr_ad_set;

    body() @driver.clock is only {
        var data : list of byte;
       

        // access mapped address   
        message(LOW, "Will now access random mapped address");

        mapped_region = driver.addr_map.alloc_from_set(
            driver.addr_map.occupied_addrs,
            0,     // min address
            0x222, // max address
            4,     // min size
            4,     // max size
            4);    // alignement
        
        write_mem mapped_region.get_address() 0x44;
        wait [10] * cycle;
        read_mem mapped_region.get_address() data mapped_region.get_size();
        wait [10] * cycle;

        // access unmapped address   
        message(LOW, "Will now access random unmapped address");
        unmapped_region = driver.addr_map.alloc_from_set(
            driver.addr_map.free_addrs,
            0,     // min address
            0x222, // max address
            4,     // min size
            4,     // max size
            4);    // alignement
    
        write_mem unmapped_region.get_address() 0x33;
        wait [10] * cycle;
        read_mem unmapped_region.get_address() data unmapped_region.get_size();
        
        
        
        out("manually picked unmapped");
        write_mem 0 0x13131313;
        wait [10] * cycle;
        write_mem 0x230 0x1313133;
        wait [10] * cycle;
        write_mem 0x3000 0x131313;
        wait [10] * cycle;
        
    };
};
 
'>

<'
extend sys {
    init() is also {
        // Use a performance enhancement feature
        set_config(print, radix, hex);
    };
};


'>


