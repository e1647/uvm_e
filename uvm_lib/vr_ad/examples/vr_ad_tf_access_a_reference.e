/*-------------------------------------------------------------------------  
File name   : vr_ad_tf_access_a_reference.e 
Title       : Access from any TCM
Project     : vr_ad examples
  
Created     : 2015
  
Description : A variation of vr_ad_access_a_reference.e, 
              with RSD defined as Testflow Sequencers
  
            : Example of executing read/write_reg on a register in the
            : shadow model, and not on a local variable/field. 
            :
            : The immediate advantage of this capability is reducing
            : amount of code - no need to define a field per each 
            : register accessed in the sequence.
            :
            : When accessing registers from a TCM which is not a 
            : sequence body, this capability is even more appealing -
            : one can extend any unit, add a TCM accessing registers -
            : without having to add any fields to the containing unit.
            :
            : Note: When executing read/write_reg on a register in 
            :       the shadow model, same as when using a local field, 
            :       the shadow model is not updated! The shadow model 
            :       should always be updated only by the monitor.
            :
            : Defining the RSD as using Testflow
            :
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
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad/e/vr_ad_top;
import vr_ad/examples/vr_ad_cbus_config;
'>


<'
extend ex_c_bus_env { 
    xcore_regs : XCORE vr_ad_reg_file;
    connect_pointers() is also {   
        // Add the reg-file to the address map
        addr_map.add_with_offset(0x0, xcore_regs);
    };
};
'>

Execute read/write_reg, on local field, variables, and reference to the 
shadow model.

See that the local field and variables are modified by the action, 
but the shadow model is not.

<'
extend vr_ad_sequence_driver {
    !reg_file : XCORE vr_ad_reg_file;
};
extend ex_c_bus_env {
    connect_pointers() is also {
        reg_driver.reg_file = xcore_regs;
    };
    
    // Accessing registers from any TCM, not just a sequence
    regs_writing_tcm() @driver.clock is {
        var old_val := xcore_regs.vr_ad_rx_mode.get_cur_value();
        
        // The reference to the register file is a field in the sequence
        write_reg {.driver == reg_driver} xcore_regs.vr_ad_rx_mode keeping {
            .dest == 1;
            .frame_kind == 2;
        };
        check that xcore_regs.vr_ad_rx_mode.get_cur_value() == old_val else
          dut_error("Shadow model was modified by a write_reg!!");
    };
    
    run() is also {
        start regs_writing_tcm();
    };
};

extend MAIN HARD_RESET vr_ad_sequence {
    !tx_data_reg : VR_AD_TX_DATA  vr_ad_reg;
        
    body() @driver.clock is only {
        wait [10] * cycle;
        
        // access local field
        write_reg tx_data_reg keeping {.data == 0x34};  
        check that tx_data_reg.data == 0x34;
    };
};

extend MAIN FINISH_TEST vr_ad_sequence {
        
    body() @driver.clock is only {
       
        // access local variable
        var rx_data_reg : VR_AD_RX_DATA  vr_ad_reg;
        write_reg rx_data_reg val 0x23;
        check that rx_data_reg.get_cur_value() == 0x23;
        
        wait [10] * cycle;

    };
};  

extend MAIN POST_TEST vr_ad_sequence {
        
    body() @driver.clock is only {
                
        var old_val : uint;
        
        // Access a reference to shadow model
        
        // Access a register file referred to by my driver
        old_val = driver.reg_file.vr_ad_tx_data.get_cur_value();
        write_reg driver.reg_file.vr_ad_tx_data val 0x55;
        check that driver.reg_file.vr_ad_tx_data.get_cur_value()
          == old_val else
          dut_error("Shadow model was modified by a write_reg!!");
          
       
        wait [10] * cycle;
    };
};  


'>



<'

extend ex_c_bus_env { 
    
    run() is also {
        set_config(print, radix, hex);
        specman("set message sys.cbus_env -tag=NORMAL LOW");
        specman("set message sys.cbus_env -tag=VR_AD_MSG FULL");
    };
};

'>


Modify the bfm sequence, so that it will not update the shadow model.
This way we can check that the write_reg does not modify the model.

<'
extend ex_c_bus_sequence {
     -- Do a c_bus write
    write(address: int, data: int) @driver.clock is only {
        var tdata : byte = data;
        message(LOW,"Writing to ", address, " the data ", data);
        do write_op keeping {.address == address; .data == data};
        message(MEDIUM,"finished a WRITE transaction to ", address);
        
    };
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
