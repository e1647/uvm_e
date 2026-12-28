/*------------------------------------------------------------------------- 
File name   : xbus_master_bfm.e
Title       : Master BFM
Project     : XBus UVC
Created     : 2008
Description : This file adds master functionality to the generic BFM.
Notes       : This is a proactive sequence driver
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
All rights reserved worldwide
-------------------------------------------------------------------------*/ 

<'

package cdn_xbus;


extend MASTER xbus_bfm_u {
    // The (Verilog) Interface, implementing the interface to the DUT
    keep soft hdl_path() == "master_bfm";
    
    // Sending items to the Interface 
    drive_transaction_to_if : out method_port of drive_transaction_to_if is instance;
    keep bind(drive_transaction_to_if, external);
    keep soft drive_transaction_to_if.hdl_path() == "drive_transaction";
      

    // testflow main methods are expected to be found in the top portion 
    // of the unit to better recognize the functional behavior of the unit
    
    // Run the main master BFM in MAIN_TEST phase.
    tf_main_test() @tf_phase_clock is also {
        message(LOW, "Master BFM started");
        start drive_transfers();
        // Register the thread as running until POST_TEST, non blocking
         tf_get_domain_mgr().register_thread_by_name(me, "drive_transfers", 
                                                     POST_TEST,  FALSE);
    }; // tf_main_test()
    
    tf_reset() @tf_phase_clock is also {
        // get from Interface
    }; // tf_reset()
        
    
 
    
    // This TCM drives all phases of a transfer.
    private drive_transfer(t : MASTER xbus_trans_s) @tf_phase_clock is {
        msg_started(MEDIUM, "Driving transfer ", t);
        cur_transfer = t;
        
        var simple_t := t.convert_to_simple_trans();
        // Call the interface
        
        drive_transaction_to_if$(simple_t);
      
        t.data = simple_t.data.copy();
        msg_ended(MEDIUM, "Driving transfer", t);
    }; // drive_transfer()

    // This TCM continuously gets transfers from the driver and passes them
    // to the BFM.
    private drive_transfers() @tf_phase_clock is {
        while TRUE {
             var next_trans := driver.get_next_item();
           drive_transfer(next_trans);
            emit driver.item_done;
            
        }; 
    }; // drive_transfers()    
}; // extend MASTER xbus_bfm_u {

// in case of rerun_phase - clean the driver from previous bfm calls
extend xbus_master_driver_u {
    tf_to_clean_previous_bfm_call(next_phase: tf_phase_t) : bool is {
        result = TRUE;
    };
};
'>

