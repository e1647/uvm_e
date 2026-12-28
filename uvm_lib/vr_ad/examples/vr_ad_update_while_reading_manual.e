~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_update_while_reading_manual.e

Title       : example of checking a register during "gray zone"

Created     : 2013

Description :  This example demonstrates this use model:
                
                 1) The VE starts reading a status register
                        Starts driving read scenario on the bus
                 2) The register is being chaged, due to some event
                 3) The read via the bus ends, compare() is called
  
                    the compare is of the value that was loaded to the 
                    bus prior the change in the register, against the
                    value in the shadow model - which is the new value
     
  
              This example does not use a real DUT, rather imitating this
              cycles-consuming-bus-access in the vr_ad_execute_op
  
  
              no automatic copy aside, do it here in execute_op
  
Notes       :
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2013 Cadence Design Systems, Inc.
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
import  vr_ad/examples/vr_ad_cbus_config;


// Reg model:
//

extend vr_ad_reg_file_kind : [MY_REGS];
extend MY_REGS vr_ad_reg_file {
   keep soft size == 256;
    
    
    post_generate() is also {
        // Update of read start - informing vr_ad when the register is being done - 
        // is NOT to be automatically.
        // I will call when I see that a register is being read.
        set_automatic_update_of_read_start(FALSE);
    };
};
reg_def STATUS MY_REGS  8'h00 { 
   reg_fld sts       : uint(bits:8) : RW : 0 : cov;
};
reg_def COUNTERS MY_REGS  8'h08 { 
   reg_fld bad_events       : uint(bits:4) : RW : 0 : cov;
   reg_fld good_events      : uint(bits:4) : RW : 0 : cov;
};

extend ex_c_bus_env {
    reg_file : MY_REGS vr_ad_reg_file;
    
    connect_pointers() is also {
        reg_file.reset();
        reg_driver.env = me;
        addr_map.add_with_offset(0x100, reg_file);
        
        specman ("set check WARNING");
    };

    // imitate a monitor updating the shadow model because of some event
    update_shadow_model(id : int) @sys.any is {
        wait [5] * cycle;
        if id == 0 {
            reg_file.MY_REGS'status.set_field("sts", 13);
            out("changed field sts to 13");
        };
        if id == 1 {
            reg_file.MY_REGS'counters.set_field("good_events", 1);
            out("changed field good_events to 1");
        };
    };

    // when decide that indeed READ started - copy the value aside
    faked_monitor_started(addr : vr_ad_addr_int,
                          data : list of byte ) @sys.any is {
        wait cycle;
        
        // Informing the vr_ad that now we start a read process
        reg_file.reg_being_read(addr - reg_file.get_address(), pack(packing.high, data));
    };
    
    faked_monitor_ended(addr : vr_ad_addr_int,
                  data : list of byte ) is {
        compute addr_map.compare_and_update(addr, data);
    };
};

extend vr_ad_sequence_driver {
    !env : ex_c_bus_env;
};

// "Faking" slow response on the bus - 
// many cycles before data "loaded" to the bus, until the time it gets to the VE (and compared)
extend ex_c_bus_driver {
   vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is also {
       out("when reg data loaded on bus, value is ", result);
       c_bus_env.faked_monitor_started(op.address, op.get_lob_data());

       // delay before you give the result to the vr_ad...
       wait [20] * cycle;
       out("jurney on bus was long, I still think reg value is ", result);    
       
       // user update of read start

       c_bus_env.faked_monitor_ended(op.address, op.get_lob_data());
   };
};

 

// Test sceanrio:
//
//   start a read of a status register
//   update the shadow model of ths status register
//     although the return read value is the previous value in the
//     register and not the new one - vr_ad does not give a DUT error

extend MAIN vr_ad_sequence {
    !status   : STATUS vr_ad_reg;
    !counters : COUNTERS  vr_ad_reg;
    body() @driver.clock is only {
        wait [10] * cycle;
        
        // in parallel - reading via bus, while updating the shadow model
        start driver.env.update_shadow_model(0);
        read_reg status;
        
        
        // in parallel - reading via bus, while updating the shadow model
        start driver.env.update_shadow_model(1);
        wait [10] * cycle;
        read_reg counters;
    };
};
'>