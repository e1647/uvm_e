~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_cbus_config.e

Title       : Registers + cbus, config file.

Description : Configuration file for test examples that use the cbus environment.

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
import vr_ad_ex_c_bus;
import vr_ad_reg_def_example;
import vr_ad_reg_sequence_lib;


extend sys {
    cbus_env: ex_c_bus_env is instance;
};

////////////////////////////////////////////////////////////
// 1. Implementing vr_ad_execute_op() for the specific eVC.
////////////////////////////////////////////////////////////
extend ex_c_bus_driver {
   reg_seq : ex_c_bus_sequence;
       keep reg_seq.driver == me;
    
   vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is {
      if op.direction == WRITE {
         reg_seq.write(op.address, op.get_data());
      } else {
         result = pack(packing.low,reg_seq.read(op.address));
      };
   };
};

// make the c_bus main sequence silent
extend MAIN ex_c_bus_sequence {
    keep count == 0;
};

//////////////////////////////////////////////////////////////////////
// 2. Adding the address map, register files, and the registers.
//////////////////////////////////////////////////////////////////////
extend vr_ad_map_kind : [EX_CBUS_MAP];
// instantiate the address map and the RSD
extend ex_c_bus_env {
    addr_map : EX_CBUS_MAP vr_ad_map;
    reg_driver: vr_ad_sequence_driver is instance;
       keep reg_driver.default_bfm_sd == driver;
       keep reg_driver.addr_map == value(addr_map);
    
    pre_generate() is also {
        global.uvm_vr_ad_use_sdm_msg();
        message_manager.set_screen_messages(me, VR_AD_MSG, HIGH);
    };
};


//////////////////////////////////////////////////////////////////////
// 3. Extending the monitor to update the register model.
//////////////////////////////////////////////////////////////////////
extend ex_c_bus_sequence {
     -- Do a c_bus write
    write(address: int, data: int) @driver.clock is only {
        var tdata : byte = data;
        message(MEDIUM,"started a WRITE transaction to ", address);
        do write_op keeping {.address == address; .data == data};
        message(MEDIUM,"finished a WRITE transaction to ", address);
        driver.get_enclosing_unit(ex_c_bus_env).addr_map.update(
            address,  %{tdata},{});
    };
    
    -- Do a c_bus read
    read(address: int): int @driver.clock is only {
        message(MEDIUM,"started a READ transaction from ", address);
        do read_op keeping {.address == address};
        message(MEDIUM,"finished a READ transaction from ", address);
        return  driver.get_enclosing_unit(ex_c_bus_env).addr_map.fetch(
           address,1)[:];
    };
     -- Do a c_bus write
    write_int(address: int, data: int) @driver.clock is {
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
       driver.get_enclosing_unit(ex_c_bus_env).addr_map.update(address,%{data},{});
    };
    
    -- Do a c_bus read
    read_int(address: int): int @driver.clock is {
       do read_op keeping {.address == address};
       return  driver.get_enclosing_unit(ex_c_bus_env).addr_map.fetch(address,4)[:];
    };
};


----------------------------------------------------------------------

// Use objection mechanism
extend MAIN vr_ad_sequence {
   keep soft prevent_test_done;
};
'>
