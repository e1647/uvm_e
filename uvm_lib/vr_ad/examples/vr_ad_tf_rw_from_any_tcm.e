/*-------------------------------------------------------------------------  
File name   : vr_ad_tf_rw_from_any_tcm.e 
Title       : Access from any TCM
Project     : vr_ad examples
Created     : 2015
Description :
            : A variation of vr_ad_rw_from_any_tcm.e, 
            : with RSD defined as Testflow Sequencers
  
            : Example of calling read/write_reg from any TCM, not just a 
            : sequence body
            : 
            : Demonstrating read_reg, write_reg and write_reg_fields,
            : from sequence body and from a regular TCM.
            :
            : When exeucting read/write_reg from a TCM which is not a
            : sequence body, constrain the vr_ad_operation.driver
            : to point to an instance of the vr_ad_sequence_driver.
            :
            :  Defining the RSD as using Testflow
            :
            : See also the example vr_ad_access_a_reference.e 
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
        // Add the mapped reg-file to the address map
        addr_map.add_with_offset(0x0, xcore_regs);
    };
};
'>


Scenario #1:

Sequence performing some writes 
TCM performing some reads
See that it gets correct values

<'
extend MAIN ENV_SETUP vr_ad_sequence {
    !tx_data_reg : VR_AD_TX_DATA  vr_ad_reg;
    !tx_mode_reg : VR_AD_TX_MODE  vr_ad_reg;
    body() @driver.clock is only {
        wait [10] * cycle;
        write_reg tx_data_reg keeping {.data == 0x34};  
        wait [10] * cycle;
        write_reg_fields tx_mode_reg {.resv = 4; .dest = 2};
    };
};  
extend ex_c_bus_env {
    !tx_data_reg : VR_AD_TX_DATA  vr_ad_reg;
    !tx_mode_reg : VR_AD_TX_MODE  vr_ad_reg;

    my_reg_tcm() @driver.clock is {
        wait [15] * cycle;
        read_reg {.driver == reg_driver} tx_data_reg;
        check that tx_data_reg.data == 0x34;
        wait [15] * cycle;
        read_reg {.driver == reg_driver} tx_mode_reg;
        check that tx_mode_reg.resv == 4;
        check that tx_mode_reg.dest == 2;
    };
    
    run() is also {
        start my_reg_tcm();
    };
};
'>

Scenario #2

TCM and sequence running in parallel

<'
extend MAIN HARD_RESET vr_ad_sequence {
    !rx_mode_reg : VR_AD_RX_MODE  vr_ad_reg;
    !rx_data_reg : VR_AD_RX_DATA  vr_ad_reg;
    !tx_mode_reg : VR_AD_TX_MODE  vr_ad_reg;
    !tx_data_reg : VR_AD_TX_DATA  vr_ad_reg;

    body() @driver.clock is only {
        wait [16] * cycle;
        
        // just some random accesses
        write_reg rx_mode_reg keeping {.dest == 0};
        wait [16] * cycle;
        write_reg rx_data_reg val 0x44;
        wait [16] * cycle;
        read_reg tx_mode_reg;
        wait [16] * cycle;
        read_reg rx_data_reg;
        wait [16] * cycle;
        write_reg tx_mode_reg;
        
        read_reg rx_mode_reg;
        check that rx_mode_reg.resv == 1;
        check that rx_mode_reg.valid_frame == 1;
        check that rx_mode_reg.dest == 0;
        read_reg rx_data_reg;
        check that rx_data_reg.data == 0x88;
        read_reg tx_data_reg;
        check that tx_data_reg.data == 0x22;
    };
};
extend ex_c_bus_env {
    !rx_mode_reg : VR_AD_RX_MODE  vr_ad_reg;
    !rx_data_reg : VR_AD_RX_DATA  vr_ad_reg;

    my_reg_tcm() @driver.clock is also {
        wait [15] * cycle;
        write_reg_fields {.driver == reg_driver} rx_data_reg {.data = 0xbb};
        print rx_data_reg;
        read_reg {.driver == reg_driver} tx_mode_reg;
        wait [15] * cycle;
        read_reg {.driver == reg_driver} tx_data_reg;
        wait [15] * cycle;
        read_reg {.driver == reg_driver} rx_mode_reg;

        write_reg_fields {.driver == reg_driver} rx_mode_reg {
            .resv = 1;
            .valid_frame = 1;
        };
        write_reg {.driver == reg_driver} rx_data_reg keeping {
            .data == 0x88;
        };
        write_reg {.driver == reg_driver} tx_data_reg val 0x22;
    };
};

'>

<'

extend ex_c_bus_env { 
    
    run() is also {
        set_config(print, radix, hex);
        specman("trace vr_ad FULL");
    };    
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
