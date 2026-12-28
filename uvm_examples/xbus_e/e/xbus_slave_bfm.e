/*------------------------------------------------------------------------- 
File name   : xbus_slave_bfm.e
Title       : Slave BFM
Project     : XBus UVC
Created     : 2008
Description : This file adds slave functionality to the generic BFM.
Notes       : This is a re-active sequence driver
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2015 Cadence Design Systems, Inc.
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

package cdn_xbus;



extend SLAVE xbus_bfm_u {
    
    // Sending items to the Interface 
	#ifndef XCORE_VERSION_2_0_1{
    drive_response_to_if : out method_port of drive_response_to_if is instance;
    keep bind(drive_response_to_if, external);
    keep soft drive_response_to_if.hdl_path() == "drive_response";

};
    started_write(new_transfer : MONITOR xbus_trans_s ) is also {
        driver.transfer = new_transfer;
    };

            
            
    
    // testflow main methods are expected to be found in the top portion of the
    // unit to better recognize the functional behavior of the unit
    // Run the main slave BFM in MAIN_TEST phase.
    tf_main_test() @tf_phase_clock is also {
        start drive_responses();
        // Register the thread as running until POST_TEST, non blocking
        tf_get_domain_mgr().register_thread_by_name(me, "drive_responses", 
                                                    POST_TEST, FALSE);
    }; // tf_main_test()

    // default values during reset phase
    tf_reset() @tf_phase_clock is also {
        // @@ get from the reset Interface
    };
    
    // This field is a pointer to the slave's configuration unit.
    // (e.g. min/max address).
    config : xbus_slave_config_u;
        
    
    // This TCM is the main BFM loop that continually detects transfers
    // received by this slave and responds to them as required. 
    private drive_responses() @tf_phase_clock is { 
        message(LOW, "Slave BFM started");
        var resp     : xbus_slave_response_s;
        var simple_r : xbus_simple_resp;
        
        while TRUE {  
            sync @agent_monitor.agent_trans_started;  

            resp = driver.try_next_item();
            cur_transfer = resp.transfer;
            simple_r = resp.convert_to_simple_resp();
            
            message(LOW, "response to ", simple_r.address );
            #ifndef XCORE_VERSION_2_0_1{
            drive_response_to_if$(simple_r);
            };
            emit driver.item_done;
            wait cycle;
        }; // while TRUE
        message(LOW, "Slave BFM ended");        
    }; // drive_responses()
    
}; // extend SLAVE xbus_bfm_u {

// in case of rerun_phase - clean the driver from previous bfm calls
extend xbus_slave_driver_u {
    tf_to_clean_previous_bfm_call(next_phase: tf_phase_t) : bool is {
        result = TRUE;
    };
};
'>

