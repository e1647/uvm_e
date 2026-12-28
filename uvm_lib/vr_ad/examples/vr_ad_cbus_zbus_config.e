~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_cbus_zbus_config.e
            :
Title       : Registers + cbus, config file.
            :
Description : Configuration file for test examples that use two buses -
            : c_bus and z_bus.
            : Also defines the vr_ad_execute_op() of both BFM drivers.
            :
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
import vr_ad/e/vr_ad_top;
import vr_ad_ex_c_bus;
import vr_ad_ex_z_bus;
import vr_ad_reg_def_example;
import vr_ad_reg_sequence_lib;


extend sys {
    env : mult_buses_env is instance;
};

unit mult_buses_env {
    cbus_env: ex_c_bus_env is instance;
    zbus_env: ex_z_bus_env is instance;
};

//////////////////////////////////////////////////////////////////////
// 1. Adding the address map, register files, and the registers.
//////////////////////////////////////////////////////////////////////
extend vr_ad_map_kind : [EX_MAP];

// instantiate the address map and the RSD
extend mult_buses_env {
    addr_map   : EX_MAP vr_ad_map;
    xcore_regs : XCORE vr_ad_reg_file;

   reg_driver  : vr_ad_sequence_driver is instance;
       keep soft reg_driver.default_bfm_sd == cbus_env.driver;
       keep reg_driver.addr_map == value(addr_map);

    connect_pointers() is also {   
        // Add the mapped reg-file to the address map
        addr_map.add_with_offset(0x0, xcore_regs);
        
        cbus_env.driver.rsd = reg_driver;
        zbus_env.driver.rsd = reg_driver;
     
        reg_driver.ex_c_bus_driver = cbus_env.driver;
        reg_driver.ex_z_bus_driver = zbus_env.driver;
    };
};

// Have in the sequence driver a reference to the env addr map and the BFM drivers,
// for easy access from within sequences

extend vr_ad_sequence_driver {
    !ex_c_bus_driver : ex_c_bus_driver;
    !ex_z_bus_driver : ex_z_bus_driver;
};

extend ex_c_bus_driver {
    !rsd : vr_ad_sequence_driver;
};
extend ex_z_bus_driver {
    !rsd : vr_ad_sequence_driver;
};

----------------------------------------------------------------------


////////////////////////////////////////////////////////////
// 2. Implementing vr_ad_execute_op() for the cbus eVC.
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
// 3. Implement the sequence read & write TCMs.
//    Note that since there is no real DUT, the sequence itself 
//    updates the address map.
//    In real UVCs, the update of the address map shold be done by
//    the monitor, when recognizing registers accesses.
//////////////////////////////////////////////////////////////////////
extend ex_c_bus_sequence {
     -- Do a c_bus write
    write(address: int, data: int) @driver.clock is only {
       var tdata : byte = data;
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
//       driver.rsd.addr_map.update(address,%{tdata},{});
    };
    
    -- Do a c_bus read
    read(address: int): int @driver.clock is only {
       do read_op keeping {.address == address};
       return driver.rsd.addr_map.fetch(address,1)[:];
    };
     -- Do a c_bus write
    write_int(address: int, data: int) @driver.clock is {
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
       // driver.rsd.addr_map.update(address,%{data},{});
    };
    
    -- Do a c_bus read
    read_int(address: int): int @driver.clock is {
       do read_op keeping {.address == address};
       return driver.rsd.addr_map.fetch(address,4)[:];
    };
};


----------------------------------------------------------------------


////////////////////////////////////////////////////////////
// 1. Implementing vr_ad_execute_op() for the zbus eVC.
////////////////////////////////////////////////////////////
extend ex_z_bus_driver {
   reg_seq : ex_z_bus_sequence;
       keep reg_seq.driver == me;
   vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is {
      if op.direction == WRITE {
         reg_seq.write(op.address, op.get_data());
      } else {
         result = pack(packing.low,reg_seq.read(op.address));
      };
   };
};

// make the z_bus main sequence silent
extend MAIN ex_z_bus_sequence {
    keep count == 0;
};




//////////////////////////////////////////////////////////////////////
// 3. Implement the sequence read & write TCMs.
//    Note that since there is no real DUT, the sequence itself 
//    updates the address map.
//    In real UVCs, the update of the address map shold be done by
//    the monitor, when recognizing registers accesses.
//////////////////////////////////////////////////////////////////////
extend ex_z_bus_sequence {
     -- Do a z_bus write
    write(address: int, data: int) @driver.clock is only {
       var tdata : byte = data;
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
      // driver.rsd.addr_map.update(address,%{tdata},{});
    };
    
    -- Do a z_bus read
    read(address: int): int @driver.clock is only {
       do read_op keeping {.address == address};
       return driver.rsd.addr_map.fetch(address,1)[:];
    };
     -- Do a z_bus write
    write_int(address: int, data: int) @driver.clock is {
       message(MEDIUM,"started a WRITE transaction ");
       do write_op keeping {.address == address; .data == data};
       message(MEDIUM,"finished a WRITE sequence ");
       //driver.rsd.addr_map.update(address,%{data},{});
    };
    
    -- Do a z_bus read
    read_int(address: int): int @driver.clock is {
       do read_op keeping {.address == address};
       return driver.rsd.addr_map.fetch(address,4)[:];
    };
};


----------------------------------------------------------------------

// Use objection mechanism
extend MAIN vr_ad_sequence {
   keep soft prevent_test_done;
};
'>
