/*-------------------------------------------------------------------------  
File name   : vr_ad_tf_mult_bfms.e 
Title       : Multiple BFMs
Project     : vr_ad examples
  
Created     : 2015
  
Description : A variation of vr_ad_mult_bfms.e, 
              with RSD defined as Testflow Sequencers
            :
            : Example of implementing one registers sequence driver,
            : using mutliple BFMs for executing accesses to the DUT.
            : The environment is of a DUT interfacing two buses - 
            : cbus and zbus.
            :   
            :                      DUT
            :                    ----------
            :          cbus      |        |     zbus 
            :    ----------------|        |---------------
            :                    |        |
            :                    ----------
            : 
            : Chosing the BFM for executing the vr_ad operations is done 
            : in two ways:
            :   1) Controlling the sequence driver default_bfm_sd field
            :   2) Constraining the vr_ad_operation and vr_ad_sequence 
            :      dest_driver field
            :
            :  Defining the RSD as using Testflow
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
import vr_ad/examples/vr_ad_cbus_zbus_config;
'>



Choosing default BFM driver, constraining sequence driver default_bfm_sd

<'
extend mult_buses_env {
    keep soft reg_driver.default_bfm_sd == cbus_env.driver;
};

'>


Choosing BFM driver for specific actions/sequences, constraining the 
vr_ad_operation and vr_ad_sequence dest_driver field.

<'
extend vr_ad_sequence_kind : [WRITE_AND_READ];

extend WRITE_AND_READ vr_ad_sequence {
    !tx_data_reg : VR_AD_TX_DATA  vr_ad_reg;
    
    body() @driver.clock is only {
        write_reg tx_data_reg keeping {.data == 34};  
        read_reg tx_data_reg;
    };
};
    
extend MAIN INIT_LINK vr_ad_sequence {
    !write_read_seq : WRITE_AND_READ vr_ad_sequence;

    body() @driver.clock is only {
        
        // The driver to drive this sequence to the DUT is c_bus driver,
        // the default driver
        do write_read_seq;
    };
};

extend MAIN MAIN_TEST vr_ad_sequence {
    !tx_mode_reg    : VR_AD_TX_MODE  vr_ad_reg;

    body() @driver.clock is only {
               
        // The driver to drive this access to the DUT is c_bus driver,
        // the default driver
        write_reg tx_mode_reg keeping {.dest == 1};
    };
};
extend MAIN FINISH_TEST vr_ad_sequence {
    !write_read_seq : WRITE_AND_READ vr_ad_sequence;

    body() @driver.clock is only {
        
        // The driver to drive this sequence to the DUT is z_bus driver,
        do write_read_seq keeping {.dest_driver == driver.ex_z_bus_driver};
    };
};
extend MAIN POST_TEST vr_ad_sequence {
    !tx_mode_reg    : VR_AD_TX_MODE  vr_ad_reg;

    body() @driver.clock is only {
               
        // The driver to drive this access to the DUT is z_bus driver,
        write_reg {.dest_driver == driver.ex_z_bus_driver}
                                        tx_mode_reg keeping {.dest == 1};
    };
};
'>

<'
extend ex_z_bus_env { 
    keep soft logger.verbosity == MEDIUM;
};
extend ex_c_bus_env { 
    keep soft logger.verbosity == MEDIUM;
};

extend sys {
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
