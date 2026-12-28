/*------------------------------------------------------------------------- 
File name   : xbus_arbiter_bfm.e
Title       : Arbiter BFM
Project     : XBus UVC
Created     : 2008
Description : This file adds arbiter functionality to the generic BFM.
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
extend ACTIVE ARBITER xbus_agent_u{
 
	bfm_intercation_mode : bfm_intercation_mode_t;
	keep soft bfm_intercation_mode == DRIVE_ARBITRATION_SCHEME;
	keep bfm.bfm_intercation_mode == read_only(bfm_intercation_mode);
	
};

define NUM_OF_MASTER 2;


extend ARBITER xbus_bfm_u {
    
    keep soft hdl_path() == "bus_arbiter";
	
    event arb_started is @arb_started_iep$;
    event arb_ended is @arb_ended_iep$;
    
		
    get_all_requesters_if : out method_port of get_all_requesters_if is instance;
    keep bind(get_all_requesters_if, external);
    keep soft get_all_requesters_if.hdl_path() == "get_all_requesters";
    

    handle_arbitration_if : out method_port of handle_arbitration_if is instance;
    keep bind(handle_arbitration_if, external);
    keep soft handle_arbitration_if.hdl_path() == "handle_arbitration";

    
    arbitration_scheme_if : out method_port of arbitration_scheme_if is instance;
    keep bind(arbitration_scheme_if, external);
    keep soft arbitration_scheme_if.hdl_path() == "arbitration_scheme";
	
    arb_started_iep : in event_port is instance;
    keep bind(arb_started_iep, external);
    keep arb_started_iep.hdl_path() == "arb_started";
	 
    arb_ended_iep : in event_port is instance;
    keep bind(arb_ended_iep, external);
    keep arb_ended_iep.hdl_path() == "arb_ended";
 	
    flag : bool;
    masters : list of MASTER xbus_agent_u;
    masters_req : list of int;
    keep soft masters_req.size()==0;
    !current_granted_master : MASTER xbus_agent_u;
    bfm_intercation_mode : bfm_intercation_mode_t;
    selected_master : int;
    arbitration_scheme : arbitration_scheme_t;
    keep soft arbitration_scheme ==  ASCENDING;
    
    
    tf_init_dut() @tf_phase_clock is also {
        message(LOW, "Arbiter BFM started");
        start drive_transfers();
        // Register the thread as running until POST_TEST, non blocking
        tf_get_domain_mgr().register_thread_by_name(me, "drive_transfers", 
                                                    POST_TEST,FALSE);
    };
	
	
    
	
    handle_arbitration() @sys.any is {
        if(flag) {
            //return list of masters that raised request
            get_all_requesters_if$(masters_req);	
		        
            message(HIGH, "bfm_intercation_mode: ",bfm_intercation_mode);
            if (bfm_intercation_mode == DRIVE_SEQUENCE_ITEMS) {
                driver.requests.clear();
                
                for i from 0 to (masters_req.size()-1) {
                    driver.requests.add(masters[masters_req[i]]);
                };
		
                var decision := driver.try_next_item();
                message(HIGH, "the decision is:",decision);
                if decision == NULL {
                    /// error("Arbiter sequence driver provided NULL arbitration decision");
                    return; 
                };
                
                
                current_granted_master = decision.granted_master;
                messagef(HIGH, "Arbitration choose: ") {
                    if current_granted_master == NULL {
                        out(" NULL (no requests pending)");
                    } 		else {
                        out(current_granted_master.agent_name);
                    };
                };
                
                var num_id := current_granted_master.id;
                //sent to interface the num id of current_granted_master
                handle_arbitration_if$(num_id);
                
                sync @arb_ended;
                emit driver.item_done; 

            }
              else  // if (arbiter.bfm_intercation_mode == DRIVE_ARBITRATION_SCHEME)		 
              {	 
                selected_master = arbitration_scheme.as_a(int);
                message(HIGH,"selected_master is", selected_master);
                arbitration_scheme_if$(selected_master); 
                for each(master) in masters {
                    if master.id==selected_master {
                        current_granted_master=master;
                    };
                };
                
                sync @arb_ended;
                
                // emit driver.item_done;
            };
            //		
        }   
    };//end handle_arbitration()
	
	
    private drive_transfer() @sys.any is {
        --waits to start the arbitration BFM by raise start
        sync @arb_started;
        flag=TRUE;
        handle_arbitration();
        flag=FALSE;
        
    }; // drive_transfer()
    
    // This TCM continually calls do_transfer() 
    
    private drive_transfers() @tf_phase_clock is {  
        
    	message(LOW, "drive_transfers");
    	while TRUE {
            drive_transfer();
        }; // while TRUE
    }; // drive_transfers()
    
}; -- extend ARBITER xbus_bfm_u {

'>
