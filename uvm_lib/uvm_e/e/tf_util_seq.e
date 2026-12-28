## UVC MSI mode checksum: 1806150192
/*-------------------------------------------------------------------------  
File name   : tf_util_seq.e
Title       : Tesflow Phases Sequences
Project     : UVM-AOP
Created     : 2008
Description : 
Notes       : 
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2008-2009 Cadence Design Systems, Inc.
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
package testflow;


extend phase_sequence {    
    terminate() is only {
        seq.stop();
    };
};


extend tf_domain_manager {
    register_sequence(seq: any_sequence, end_phase: tf_phase_t, objecting: bool = FALSE) is {
        var rfs := rf_manager.get_exact_subtype_of_instance(seq);
        cur_method = rfs.get_method("body").get_relevant_layers(rfs).top();
        register_activity(new phase_sequence with { it.seq = seq },end_phase,objecting);
    };
    
    unregister_sequence(seq: any_sequence) is {
        var ra_index: int = running_activities.first_index(it is a phase_sequence (ps) and ps.seq == seq);
        if ra_index != UNDEF {
            unregister_activity_at(ra_index);
        };
    };    

    //  clean driver
    skip_to_phase(phase: tf_phase_t) is also {
        for each in get_domain_units() {
            if it is a any_sequence_driver (d) {
                if not d.is_virtual() {
//                    d.uvm_internal_rerun();
                    start clean_driver(d);
                };
            };
        };  
    };
    
    clean_driver(d : any_sequence_driver ) @sys.tick_end is {
        if not d.is_virtual() {
            if d.tf_to_clean_previous_bfm_call(next_phase) {
                message(TESTFLOW, MEDIUM, 
                        "Cleaning get_next_item executed prior rerun_phase");
                d.clean_previous_call();
            };  
        };
        if d.tf_to_clean_do_queue(next_phase) {
            message(TESTFLOW, MEDIUM, 
                    "Cleaning driver queue");
#ifdef SPECMAN_VERSION_10_20_OR_LATER {
            for each in d.sequence_imp___pending_dos {
                it.abort(TRUE);
            };
};            
            d.sequence_imp___pending_dos.clear(); 
        } else {
            message(TESTFLOW, MEDIUM, 
                    "Note: Driver queue not being cleaned from do's issued ",
                    "prior to rerun_phase. To remove old items from driver upon",
                    " rerun_phase, extend driver.tf_to_clean_do_queue() to return TRUE");
        };
    };
};

extend any_sequence_driver {
    // clean remains from a get_next_item() issued prior the rerun_phase
    // default is FALSE 
    tf_to_clean_previous_bfm_call(next_phase: tf_phase_t) : bool is {
        result = FALSE;
    };
    
    // clean do queue
    // default is FALSE
    tf_to_clean_do_queue(next_phase : tf_phase_t) : bool is {
        result = FALSE;
    }; 
    
    // don't start pusing in run(), start in env_setup
 //   start_push_in_run() : bool is only {
   //     result = FALSE;
    //};
};

define <testflow_sequence_ext'statement> "sequence_testflow <seq'name> using created_driver[ ]=[ ]<driver'name>,[ ]created_kind[ ]=[ ]<kind'name>" as {
        
    extend <driver'name> { 
        tf_testflow_unit;
        !phase_sequence: <seq'name>;
        
        event tf_phase_clock is only @clock;
        
        const tf_nonblocking: bool; 
        keep soft tf_nonblocking == FALSE;
          
        tf_phase_started(phase: tf_phase_t) is also {
            
            gen MAIN phase_sequence keeping { it.tf_phase == phase; it.driver == me };
            
#ifdef OLD_TF_NON_BLOCKING {
            // backward compatability of old (buggy) behaviour - did not register non-blocking sequences
            if not tf_nonblocking {
                tf_get_domain_mgr().register_sequence(phase_sequence,phase,TRUE);
            };
} else {                

           if tf_nonblocking {
               // Register as non blocking
               tf_get_domain_mgr().register_sequence(phase_sequence,phase, FALSE);
           } else {
               // Register as blocking
               tf_get_domain_mgr().register_sequence(phase_sequence,phase, TRUE);
           };
};
            
            messagef(TESTFLOW,HIGH,"\tstarting %s %s\n",phase,phase_sequence);
            phase_sequence.start_sequence();
        };
        

        // upon rerun_phase - do internal_rerun, so will clean the cur activity
       /// @@@
        
        // suppress launching of default MAIN sequence
        keep gen_and_start_main == FALSE;
    };

  
    extend <seq'name> {
        tf_phase: tf_phase_t;
        
        on ended {
            if parent_sequence == NULL {
                driver.tf_get_domain_mgr().unregister_sequence(me);
            };
        };
        
        on stopped {
            if parent_sequence == NULL {
                driver.tf_get_domain_mgr().unregister_sequence(me);
            };
        };
        
        // if the sequence driver is not tf_nonblocking, it means the sequence should be registered.
        // this flag controls whether it will be blocking or not
        
     
        when MAIN <seq'name> {
               
            body() @driver.clock is only {};
                        
            when MAIN_TEST <seq'name> {
                keep soft count == 10;
                
                body() @driver.clock is only {
                    var new_naming: bool = 
                               driver.using_new_sequence_naming;
                    for i from 1 to count do {
                        if  new_naming {
                            do sub_sequence;
                        } else {
                            do sequence;
                        };
                    };
                };                
            }; //  when MAIN_TEST <seq'name>             
        };
    };
};

define <testflow_sequence'statement> "sequence <name> using testflow[ ]=[ ](<STATUS>TRUE|FALSE)[[ ],[ ]<any>]" as computed {
    result = appendf("sequence %s%s",<name>,(str_empty(<any>)?"":append(" using ",<any>))); // factor out 'testflow' option

    if <STATUS> == "FALSE" {
        return result;
    };
    
    var options: list of string;
    if <any> != "" {
        options = str_split(<any>, "/ ?, ?/");
    };
    var created_driver: string = append(<name>, "_driver");
    var created_kind: string = append(<name>, "_kind");
    var the_item: string;
    
    for each (option) in options do {
        compute option !~ "/^(\w+) ?= ?(.*)$/";
        if $1 == "item" then {
	    the_item = $2;
	} else if $1 == "created_driver" then {
	    created_driver = $2;
	} else if $1 == "created_kind" then {
	    created_kind = $2;
        };
    };

    result = appendf("{%s; sequence_testflow %s using created_driver = %s, created_kind = %s;}",result,<name>,created_driver,created_kind);
};

'>
