## UVC MSI mode checksum: 774144795
/*-------------------------------------------------------------------------  
File name   : tf_util_unit.e                               
Title       : Testflow Phases Types & Implementation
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

type tf_phase_t: [
    ENV_SETUP, 
    HARD_RESET,
    RESET, 
    INIT_DUT,
    INIT_LINK, 
    MAIN_TEST, 
    FINISH_TEST,
    POST_TEST];

struct tf_defined_phase_t {
    defined_phase: tf_phase_t;
    existing_phase: tf_phase_t;
    after: bool;
};

extend global {
    tf_all_phases: list of tf_phase_t;
    tf_all_defined_phases: list of tf_defined_phase_t;
    tf_all_defined_timeouts : list of time;
    
    tf_add_pre_defined_phases() is {
        tf_all_phases = {ENV_SETUP; HARD_RESET; RESET; INIT_DUT;
                         INIT_LINK; MAIN_TEST;  FINISH_TEST; POST_TEST};
    };
    
    tf_is_after(phase1 : tf_phase_t, phase2 : tf_phase_t) : bool is {
        if tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        return (tf_all_phases.first_index(it == phase1) > 
                tf_all_phases.first_index(it == phase2));
    };
    tf_is_after_or_same(phase1 : tf_phase_t, phase2 : tf_phase_t) : bool is {
        if tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        return (tf_all_phases.first_index(it == phase1) >= 
                tf_all_phases.first_index(it == phase2));
    };
};

type tf_domain_t: [DEFAULT = 0];

type tf_generic_domain_t: tf_domain_t;

extend tf_generic_domain_t: [UNDEFINED = UNDEF];

// Tag for the utility messages
extend message_tag: [TESTFLOW];

// Tag for the threads debugging messages
extend message_tag: [TESTFLOW_THREAD];

// Tag for debugging user's code using the utility
extend message_tag: [TESTFLOW_EX];

struct phase_activity {
    start_phase     : tf_phase_t;
    end_phase       : tf_phase_t;
    blocking        : bool;
    running_struct  : any_struct;
    blocking_method : rf_method_layer;
    terminate() is undefined;    
};

struct phase_thread like phase_activity {
    handle          : thread_handle;
    
    terminate() is {
        start sys.terminate_thread(handle);
    };
};

struct phase_sequence like phase_activity {
    seq: any_sequence; 
};

unit tf_domain_manager {
    logger: message_logger is instance;

    private !units: list of any_unit;
    
    get_domain_units() : list of any_unit is {
        return units;
    };
    
    package const domain: tf_domain_t;
    
    get_domain(): tf_domain_t is {
        return domain;
    };
    
    event curr_phase_done;
    event curr_phase_killed;
    event new_phase_starting;
    
    private !curr_phase: tf_phase_t;
    private !actual_curr_phase: tf_phase_t;
    private !next_phase: tf_phase_t;
    
    finished_last_phase : bool;
    
    tf_phase_index(phase : tf_phase_t) : uint  is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        result = global.tf_all_phases.first_index(it == phase);
        if result == UNDEF {
            // did not place defined phases?
            global.place_defined_phases();
        };
        result = global.tf_all_phases.first_index(it == phase);        
    };

    get_current_phase(): tf_phase_t is {
        return actual_curr_phase;
    };
    
    register(u: any_unit) is {
        if units.has(it == u) {return};
        units.add(u);
    };
    
    private !done_objection_counter: list of int;
    private !done_objection_drain_time: list of uint;
    private !phase_execution_finished: bool;
    
    raise_phase_done_objection(phase: tf_phase_t) is {
        done_objection_counter[tf_phase_index(phase)] += 1;
    };
    
    
    postponed_objection_drop(phase: tf_phase_t) @sys.any is {
        var i := tf_phase_index(phase);
        wait [done_objection_drain_time[i]] * cycle;
        // after drain time  
        done_objection_counter[i] -= 1;        
        // if we are still in same phase check if end of phase
        if actual_curr_phase == phase {
            if done_objection_counter[i] == 0 {
                emit curr_phase_done;
            };
        };
    };
    
    drop_phase_done_objection(phase: tf_phase_t) is {
        var i := tf_phase_index(phase);
        assert done_objection_counter[i] > 0;
        
        if done_objection_drain_time.size() > i and
          done_objection_drain_time[i] != UNDEF {
            start postponed_objection_drop(phase);
        } else {
            done_objection_counter[i] -= 1;        
            if actual_curr_phase == phase and
              done_objection_counter[i] == 0 {        
                emit curr_phase_done;
            };
        };
    };
    
    phase_execution_finished(): bool is {
        return phase_execution_finished;
    };

    private !running_activities: list of phase_activity;
    private !curr_phase_called_by_rerun  : bool;
    private !next_phase_called_by_rerun  : bool;
    private next_phase_in_same_cycle : bool;
    
    // By default - no. Wait for start of next tick before starting next phase
    keep next_phase_in_same_cycle == FALSE;
    
    register_activity(pa: phase_activity, 
                      end_phase: tf_phase_t,
                      blocking: bool = FALSE) is {
        pa.start_phase = curr_phase;
        pa.end_phase = end_phase;
        pa.blocking = blocking;
        pa.blocking_method = cur_method;
        running_activities.add(pa);
        if blocking {
             raise_phase_done_objection(end_phase);
        };
        
        if tracing_threads {
            var extension_mode : rf_extension_mode ;
            extension_mode = cur_method.get_extension_mode();
                var thread_string  : string;
                var msg_id         : string;
                if pa is a phase_thread {
                    thread_string = append(" ", cur_tcm, "() of ", pa.running_struct); 
                    msg_id = append("Register thread to ", end_phase);
                    
                };
                if pa is a phase_sequence (ps) {
                    thread_string = append(" ", ps.seq); 
                    msg_id = append("Register sequence to ", end_phase);
                };
                
            if extension_mode != empty {
                thread_string = append(thread_string, ", last extended at line ",
                                       cur_method.get_source_line_num(),
                                       " in @",
                                       cur_method.get_module().get_name());
            };
            msg_started(TESTFLOW_THREAD, HIGH, msg_id, pa) {
                it.body_text = append(blocking ? "blocking " : "non-blocking ", pa, thread_string)};
            
        };
        cur_method = NULL;
    };
    
    unregister_activity_at(index: int) is {
        var pa: phase_activity = running_activities[index];
        if tracing_threads {
            var msg_id         : string;
            if pa is a phase_thread {
                msg_id = append("Register thread to ", pa.end_phase);
            };
            if pa is a phase_sequence (ps) {
                msg_id = append("Register sequence to ", pa.end_phase);
            };
                
            msg_ended(TESTFLOW_THREAD, HIGH, msg_id, pa){ 
                it.body_text = append(pa.blocking ? "blocking " : "non-blocking ", 
                                      pa)};
        };
        running_activities.delete(index);
        if pa.blocking {
            drop_phase_done_objection(pa.end_phase);
        };
    };
   
   
    
    register_thread(th: thread_handle = UNDEF, 
                    end_phase: tf_phase_t = (UNDEF).as_a(tf_phase_t), 
                    blocking: bool = TRUE,
                    instance: any_struct = NULL) is {
        var pt := new phase_thread with {
                it.running_struct = instance;
                it.handle = 
                   (th == UNDEF ? scheduler.get_current_handle() : th);
        };   
        var ep := end_phase == (UNDEF).as_a(tf_phase_t) ? get_current_phase()
                                                        : end_phase;
        register_activity(pt, ep, blocking);
        
       
    };   
    
    private !cur_method : rf_method_layer;
    private !cur_tcm : string;
    tracing_threads : bool;
    keep tracing_threads == FALSE;
    
    register_thread_by_name(instance: any_struct, 
                            tcm_name: string, 
                            end_phase: tf_phase_t = (UNDEF).as_a(tf_phase_t), 
                            blocking: bool = TRUE) is {
        var thl: list of thread_handle = 
          scheduler.get_handles_by_name(instance,tcm_name);
         
        if thl.size() != 1 {
            error(append("Cannot register thread '", tcm_name, "'. ", 
                         thl.is_empty() ? "No" : "Multiple", 
                         " running threads by that name" ));
        };
        cur_tcm = tcm_name;

        if tcm_name == "tf_phase_wrapper" {
            tcm_name = append("tf_", str_lower(curr_phase.to_string()));
            cur_tcm = append("the phase TCM ", tcm_name);
        };
        
        if instance != NULL {
            var met := 
              rf_manager.get_exact_subtype_of_instance(instance).
              get_method(tcm_name);
        
            if met != NULL {
                cur_method = met.get_layers().top();
            };
        };
        
        register_thread(thl[0],end_phase,blocking, instance);
    };
    
    unregister_thread(th: thread_handle = UNDEF) is {
        var ra_index : int =
          running_activities.first_index(it is a phase_thread (pt)
                                         and pt.handle ==
                                         (th == UNDEF
                                          ? scheduler.get_current_handle()
                                          : th));
       
        if ra_index != UNDEF {
            var phase_thread := running_activities[ra_index];
            unregister_activity_at(ra_index);
        };
    };
        
    
    skip_to_phase(phase: tf_phase_t) is {
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
        msg_info(TESTFLOW, HIGH, append("Skipping to phase ", phase), me){
                   it.body_text = " "};
};
        
        check that not finished_last_phase else
          dut_error("Cannot skip/rerun phase - already finished execution of last phase, ",  
                    tf_all_phases.top());
        next_phase_called_by_rerun = TRUE;
        emit curr_phase_killed;
        next_phase = phase;
        kill_phase_threads();
        drop_objections();
    };
    
    drop_objections () is {
        var all_known_objections :=  all_values(objection_kind);
        for each (o) in all_known_objections {
            for each (u) in get_domain_units() {
                if u.tf_to_drop_raised_objection(o, next_phase) {
                    u.drop_objection(o)
                };
            };
        };
    };
    
    
 
    rerun_phase(phase: tf_phase_t) is {
        if global.tf_is_after(phase, curr_phase) {
            error("Trying to rerun phase ", phase,
                  " during the earlier phase ",curr_phase);
        };
        next_phase_called_by_rerun = TRUE;
        skip_to_phase(phase);
    };
    
    kill_phase_threads() is {
        for each (thread) in reverse running_activities do {
            if global.tf_is_after_or_same(thread.start_phase,
                                          next_phase) or
              global.tf_is_after(next_phase, thread.end_phase)  {
                running_activities.delete(index);
                if thread.blocking {
                     drop_phase_done_objection(thread.end_phase);
                };
                thread.terminate();
            };
        };
    };
    
    get_next_phase() : tf_phase_t is {
        result = next_phase;
    };

    sync_with_phase(phase: tf_phase_t) @sys.any is {
        if global.tf_is_after_or_same(curr_phase, phase) { 
            // fall through if holds initially
            return;
        };
        sync true( global.tf_is_after_or_same(curr_phase, phase)) @new_phase_starting;
    };
    
    current_phase_called_by_rerun(): bool is {
        return curr_phase_called_by_rerun;
    };

    private !phase_invocation_counter: list of int;

    get_invocation_count(phase: tf_phase_t): int is {
        var i := tf_phase_index(phase);
        return phase_invocation_counter[i];
    };

    private !phase_timeout: list of time;
    private !phase_default_timeout: list of time;
    private !ignore_timeout: bool;
    private !timeout_on_sim_time: bool;
    private !error_on_timeout : bool;
    
    add_timeout(new_time: time) is {
        phase_timeout.add(new_time);
    };
    
     insert_timeout(phase_index : uint, new_time: time) is { 
        phase_default_timeout.insert(phase_index,{new_time});
        phase_timeout.insert(phase_index,{new_time});
    };
    
    set_timeout_on() is {
        ignore_timeout = FALSE;
    };
    
    set_timeout_off() is {
        ignore_timeout = TRUE;
    };
    
    // upon timeout expire - issue an error and test will stop
    set_timeout_error() is {
        error_on_timeout = TRUE;
    };
    
    // upon timeout - inform of timeout, and skip to next phase
    set_timeout_noerror() is {
        error_on_timeout = FALSE;
    };
    
    
    set_timer_value(phase: tf_phase_t, value: time) is {
        var i := tf_phase_index(phase);
        
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        if phase_timeout.size() < tf_all_phases.size() or
          phase_timeout.size() <= i {
            // did not place defined phases?
            global.place_defined_phases();
        };
       
        assert phase_timeout.size() > i else 
          error ("Cannot set timer for phase ", phase,
                 ". Please use t_place_defined_phase for all the phases you define");
        phase_timeout[i] = value;
    };
    set_objection_drain_time(phase: tf_phase_t, value: uint) is {
        done_objection_drain_time[tf_phase_index(phase)] = value;
    };
    get_timeout_size() : uint is {
        result = phase_timeout.size();
    };

    get_timer_value(phase: tf_phase_t): time is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        var i := tf_phase_index(phase);
        if phase_timeout.size() < tf_all_phases.size() or
          phase_timeout.size() <= i {
            // did not place defined phases?
            global.place_defined_phases();
        };
        assert phase_timeout.size() > i else 
          error ("Cannot get timer for phase ", phase,
                 ". Please use tf_place_defined_phase for all the phases you define");


        result = phase_timeout[i];
    };
        
    
    get_all_phases_timers_s() : list of string is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        for each in global.tf_all_phases {
            result.add(append(it, " ", sys.tf_time_pretty_print(get_timer_value(it), TRUE)));
        };
    };
    
    get_all_phases_timers_t() : list of time is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        for each in global.tf_all_phases {
            result.add(get_timer_value(it));
        };
    };
    
    // Following two - for users to extend
    
    // timeout_expired()
    // hook for user extensions. called when timeout expired, right 
    // before killing the phase
    timeout_expired(phase: tf_phase_t) is empty;

    // timeout_expired_and_ignored()
    // hook for user extensions. called when timeout expired, and 
    // being ignored because ignore_timeout==FALSE.
    // phase will continue to run.
    timeout_expired_and_ignored(phase: tf_phase_t) is empty;
    
    
    
    
    // if timeout expired, cut this phase.
    // if error_on_timeout - issue an error and test will stop
    // else - give a message, and kill phase activities
    phase_timeout_expired(phase: tf_phase_t) is {
        var timeout_info : string;
        var i := tf_phase_index(phase);
        timeout_info = append("Testflow phase ", phase, 
                              " timed out for domain ", domain,
                              ". Phase timeout timer value is ",
                              sys.tf_time_pretty_print(phase_timeout[i], 
                                                       TRUE));
        if phase_timeout.size() > i and
          phase_default_timeout .size() > i {
            if phase_timeout[i] != 
              phase_default_timeout[i] then {
                timeout_info = append(timeout_info, 
                                      ", set by user code.");
            };
        };
        timeout_info = append(timeout_info,
                              " Consider increasing it using ",
                              "set_timer_value(). Using the ",
                              "\"show domain ", domain, 
                              "\" command you can see the list of ",
                              "blocking units & threads");
        
        if error_on_timeout {
            dut_error(timeout_info);
        } else {
            // inform of timeout
            
            // call user api to his own activities 
            timeout_expired(phase);
              
            // kill phase activities
            kill_phase_threads();
            phase_execution_finished = TRUE;
            release_dependents(phase);
            for each in units do {
                it.tf_phase_stopped(phase);
            };
            messagef(TESTFLOW,HIGH, " phase %s terminated on timeout\n", phase);
        };
    };
   
    pre_generate() is  also {
        
        done_objection_counter.resize(all_values(tf_phase_t).size(),
                                      FALSE,0,TRUE);
        done_objection_drain_time.resize(all_values(tf_phase_t).size(),
                                         TRUE,UNDEF,TRUE);
        phase_invocation_counter.resize(all_values(tf_phase_t).size(),
                                        FALSE,0,TRUE);
        phase_default_timeout = { 10 us; 50 us; 200 us; 200 us; 200 us; 
                          1 ms; 50 us; 10 us };
        phase_timeout = { 10 us; 50 us; 200 us; 200 us; 200 us; 
                          1 ms; 50 us; 10 us };
        
        global.tf_all_phases.clear();
        error_on_timeout = TRUE;
    };
    
    release_dependents(phase: tf_phase_t) is empty;
    
    wait_on_dependencies(phase: tf_phase_t) @sys.any is empty;

    run_testflow() @sys.any is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        curr_phase = tf_all_phases[0];
        finished_last_phase = FALSE;
        
        // Testflow activity objects to end of test
        raise_objection(TEST_DONE);
        
        while TRUE {
            // Keep 'next_phase'.
            // It might change by rerun_phase() during phase execution
            if curr_phase != tf_all_phases.top() and 
              curr_phase == next_phase then {
                next_phase = 
                  tf_all_phases[tf_all_phases.
                              first_index(it == curr_phase) + 1];  
            };
            var start_time: time = sys.time;
            var phase_done: bool = run_phase(curr_phase);
           if curr_phase == tf_all_phases.top() and
              curr_phase == next_phase then {
                finished_last_phase = TRUE;
                break;
            };
#ifdef UVM_ZERO_TIME_EMPTY_PHASE {
            if start_time == sys.time and phase_done {
                curr_phase = next_phase;
                continue;
            };
};            
            sync @sys.tick_end;
            curr_phase = next_phase;
            if not next_phase_in_same_cycle {
                wait cycle @sys.tick_start;
            };
        };
    };

    run_phase(phase: tf_phase_t): bool @sys.any is {
        // Reset counter in case this phase was previously 
        // interrupted by rerun_phase()
    	actual_curr_phase = phase;
        phase_execution_finished = FALSE;
        curr_phase_called_by_rerun = next_phase_called_by_rerun;
        next_phase_called_by_rerun = FALSE;
#ifndef SPECMAN_VERSION_11_10_OR_LATER {
        messagef(TESTFLOW,HIGH," launching phase %s\n", phase);
};

        emit new_phase_starting;
        var i := tf_phase_index(phase);
        phase_invocation_counter[i] += 1;
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
        msg_info(TESTFLOW, HIGH, append("Launching phase ", phase), me) {
            it.body_text = " "};
};
        
        var old_format : message_format;
        
#ifndef SPECMAN_VERSION_12_20_OR_LATER {
        // only older specman has loggers
        old_format = logger.get_format();
};
        for each in units do {
#ifdef SPECMAN_VERSION_12_20_OR_LATER {
            message_manager.set_message_format(me, TESTFLOW, {}, none, FALSE);
            // no logger
} #else {
            // using logger
            logger.set_format(none);
};
            messagef(TESTFLOW,HIGH,"\tstarting %s.tf_%s()\n",it,
                     str_lower(phase.to_string()));
#ifdef SPECMAN_VERSION_12_20_OR_LATER {
            tf_change_message_format();
            // no logger
} #else {
            // using logger
            logger.set_format(old_format);
};
            
            it.tf_phase_started(phase);
            it.tf_start_phase(phase); // for compatibility
            register_thread_by_name(it,"tf_phase_wrapper");
        };
        first of {
            {
                sync consume(@curr_phase_done);
                
                kill_phase_threads();                
                phase_execution_finished = TRUE;
                for each in units do {
                    it.tf_phase_ended(phase);
                };
                messagef(TESTFLOW,HIGH," phase %s done\n", phase);

                release_dependents(phase);
                wait_on_dependencies(phase);
                result = TRUE;
            };
            {
                sync consume(@curr_phase_killed);
                for each in units do {
                    it.tf_phase_stopped(phase);
                };
                messagef(TESTFLOW,HIGH,
                         " phase %s terminated\n", phase);
            };
            {
               
                if timeout_on_sim_time {
                    wait delay(phase_timeout[i]);
                } else {
                    var end_time: time = sys.time +
                      phase_timeout[i]; 
                    wait true(sys.time >= end_time);
                };
                 if ignore_timeout {
                     timeout_expired_and_ignored(phase);
                     wait not cycle; // wait indefinitely
                } else {
                    phase_timeout_expired(phase);  
                };
            };
        };
        
        
        
        
        if curr_phase == tf_all_phases.top() {             
            if not next_phase_called_by_rerun {
                // last phase ended - drop objection to end of test
                drop_objection(TEST_DONE);
            };
        };
    };
    
    

    
    tf_change_message_format() is {
#ifdef SPECMAN_VERSION_12_20_OR_LATER {
        message_manager.set_message_format(me, TESTFLOW, {}, short, FALSE);
};
    };

    run() is also {
        if not units.is_empty() {
            start run_testflow();
        };
    };
    
    
    set_next_phase_in_same_cycle(same_cycle : bool) is {
        next_phase_in_same_cycle = same_cycle;
    };
};

extend any_unit {
    tf_phase_started(phase: tf_phase_t) is empty;
    
    tf_start_phase(phase: tf_phase_t) is empty; // deprecated - for compatibility

    tf_phase_ended(phase: tf_phase_t) is empty;

    tf_phase_stopped(phase: tf_phase_t) is empty;
    
    tf_to_drop_raised_objection(o : objection_kind, 
                                next_phase: tf_phase_t) : bool is {
        result = FALSE;
    };
    
    protected tf_get_domain(): tf_generic_domain_t is {
        return UNDEFINED;
    };
    
    tf_get_domain_mgr(): tf_domain_manager is {
        return sys.tf_domain_managers.first(it.domain == tf_get_domain());
    };
    
    tf_get_default_domain(): tf_domain_t is {
        var curr_unit: any_unit = get_parent_unit();
        while  curr_unit != NULL {
            result = curr_unit.tf_get_domain();
            if result != UNDEFINED {
                return result;
            };
            curr_unit = curr_unit.get_parent_unit();
        };
        return DEFAULT;
    };
};

extend sys {
    post_generate() is first {
        place_defined_phases();
    };
    package tf_domain_managers: list of tf_domain_manager is instance;
    
    keep tf_domain_managers.size() == all_values(tf_domain_t).size();
    keep for each in tf_domain_managers {
        it.domain == all_values(tf_domain_t)[index];
    };
    
    tf_get_domain_mgr_of(domain: tf_domain_t): tf_domain_manager is {
        return tf_domain_managers.first(it.domain == domain);
    };
    
    tf_phase_before(left: tf_phase_t, right: tf_phase_t): bool is {
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};
        return tf_all_phases.first_index(it == left) < tf_all_phases.first_index(it == right); 
    };

    terminate_thread(handle: thread_handle) @tick_end is {
         scheduler.kill(handle);
    };
    
    
    // for printing timer value
    tf_is_in_scale(t: time, time_unit : time, accurate : bool) : bool is {
        result = FALSE;
        
        if accurate == FALSE and 
          t > (time_unit + time_unit/2) then {
            return (TRUE)
        };
        
        if t < time_unit then {return (FALSE)};
        if t % time_unit == 0 then {return (TRUE)};
    };
 
    tf_time_pretty_print(timer_as_int : time, accurate : bool): string is {
        
        if timer_as_int < 0 then {
            return(append("??"));
        };
        if timer_as_int == 0 then {
            return("0");
        };

        case {
            tf_is_in_scale(timer_as_int, 1 hr, accurate)  {
                return(append(timer_as_int / 1 hr, " hr"));
            };
            tf_is_in_scale(timer_as_int, 1 min, accurate)  {
                return(append(timer_as_int / 1 min, " min"));
            };
            tf_is_in_scale(timer_as_int, 1 sec, accurate)  {
                return(append(timer_as_int / 1 sec, " sec"));
            };
            // millisecond
            tf_is_in_scale(timer_as_int, 1 ms, accurate)  {
                return(append(timer_as_int / 1 ms, " ms"));
            };
            // microsecond
            tf_is_in_scale(timer_as_int, 1 us, accurate)  {
                return(append(timer_as_int / 1 us, " us"));
            };
            // nanosecond
            tf_is_in_scale(timer_as_int, 1 ns, accurate)  {
                return(append(timer_as_int / 1 ns, " ns"));
            };
            // picosecond
            tf_is_in_scale(timer_as_int, 1 ps, accurate)  {
                return(append(timer_as_int / 1 ps, " ps"));
            };
            // femtosecond
            tf_is_in_scale(timer_as_int, 1 fs, accurate)  {
                return(append(timer_as_int / 1 fs, " fs"));
            };
        };
    };
    
    
};

define <tf_testflow_unit'struct_member> "tf_testflow_unit" as {
    const tf_domain: tf_domain_t;
    keep soft tf_domain == tf_get_default_domain();

    protected tf_get_domain(): tf_generic_domain_t is {
        return tf_domain;
    };

    connect_pointers() is also {
        tf_get_domain_mgr().register(me);
    };
    rerun() is also {
    	error("Calling rerun() on test flow unit is not supported.\nPlease use rerun_phase on unit's domain manager ",tf_get_domain_mgr());
    };
    
      
    
    event tf_phase_clock;
    
    tf_env_setup() @tf_phase_clock is empty;
    tf_hard_reset() @tf_phase_clock is empty;
    tf_reset() @tf_phase_clock is empty;
    tf_init_dut() @tf_phase_clock is empty;
    tf_init_link() @tf_phase_clock is empty;
    tf_main_test() @tf_phase_clock is empty;
    tf_finish_test() @tf_phase_clock is empty;
    tf_post_test() @tf_phase_clock is empty;
    
    tf_phase_started(phase: tf_phase_t) is also {
        start tf_phase_wrapper(phase);
    };
    
    tf_dispatch_phase(phase: tf_phase_t) @sys.any is {
        
        var call_phase_tcm : bool = TRUE;
        
#ifdef UVM_ZERO_TIME_EMPTY_PHASE {
        call_phase_tcm = tf_phase_tcm_extended_by_user(phase);
};
        if call_phase_tcm {
            if phase == ENV_SETUP  { tf_env_setup(); };
            if phase == HARD_RESET { tf_hard_reset(); };
            if phase == RESET      { tf_reset(); };
            if phase == INIT_DUT   { tf_init_dut(); };
            if phase == INIT_LINK  { tf_init_link(); };
            if phase == MAIN_TEST  { tf_main_test(); };
            if phase == FINISH_TEST { tf_finish_test(); };
            if phase == POST_TEST  { tf_post_test(); };
        };    
    };
    
    tf_phase_wrapper(phase: tf_phase_t) @sys.any is {
        tf_dispatch_phase(phase);
        tf_get_domain_mgr().unregister_thread();
        messagef(TESTFLOW, HIGH, "finished %s\n", 
                 appendf("tf_%s()",str_lower(phase.to_string())));
    };
    tf_phase_tcm_extended_by_user(phase: tf_phase_t) : bool is {
        var met := rf_manager.get_exact_subtype_of_instance(me).get_method(str_lower(append("tf_", phase)));
        
        var num_of_layers : uint;
        if met != NULL {
            num_of_layers = met.get_layers().size();
        }; 
        
        return ( num_of_layers > 1);
    };
    
};

define <tf_use_defined_phase'struct_member> "tf_use_defined_phase <phase_name'name>" as computed {
    var method_name: string;
    var result_list: list of string;
    method_name = append("tf_",str_lower(<phase_name'name>),"()");
    result_list.add(append(method_name," @tf_phase_clock is empty;"));
    result_list.add("tf_dispatch_phase(phase: tf_phase_t) @sys.any is also {");

    result_list.add(append(" if phase == ", <phase_name'name>," {"));

    result_list.add(append("var call_", <phase_name'name>," := TRUE;"));

    result_list.add("#ifdef UVM_ZERO_TIME_EMPTY_PHASE {");    
    result_list.add(append("call_", <phase_name'name>,
                           " = tf_phase_tcm_extended_by_user(", <phase_name'name> ,");"));
    result_list.add("};");

    result_list.add(append(" if call_", <phase_name'name>, " {"));
    result_list.add(append( method_name, "}; }; };"));
    
    return str_join(result_list,"");
};

define <user_defined_phase'statement> "tf_define_phase <new_phase'name>[ timeout <new_timeout'num> <time_unit'name>]" as {
    extend tf_phase_t: [<new_phase'name>];
    extend sys {
        pre_generate() is also {
            tf_all_defined_timeouts.add(<new_timeout'num|200 us> <time_unit'name>);
        };
    };
};

define <place_defined_phase'statement> "tf_place_defined_phase <defined_phase'name> (<PLACE>before|after) <existing_phase'name>" as computed {
    var result_list: list of string;
    result_list.add(append("extend sys {"));
    result_list.add(append("    pre_generate() is first { "));                        
    result_list.add(append("        var new_defined_phase: tf_defined_phase_t = new;"));
    result_list.add(append("        new_defined_phase.defined_phase = ", <defined_phase'name>, ";"));
    result_list.add(append("        new_defined_phase.existing_phase = ", <existing_phase'name>, ";"));
    if <PLACE> == "after" {
        result_list.add(append("        new_defined_phase.after = TRUE;"));
    } else {
        result_list.add(append("        new_defined_phase.after = FALSE;"));
    };
    result_list.add(append("        if tf_all_defined_phases.first_index(it.defined_phase == new_defined_phase.defined_phase and  "));
    result_list.add(append("              it.existing_phase != new_defined_phase.existing_phase) "));
    result_list.add(append("             != UNDEF { "));
    result_list.add(append("            error(\"Can't place defined phase in more then one location\");"));
    result_list.add(append("        };"));
    result_list.add(append("        if tf_all_defined_phases.first_index(it.defined_phase == new_defined_phase.defined_phase) == UNDEF { "));
    result_list.add(append("            tf_all_defined_phases.add(new_defined_phase);"));
    result_list.add(append("        };"));    
    result_list.add(append("    };"));
    result_list.add(append("};"));
    
    return str_join(result_list,"");

    
};

extend global {   
place_a_phase(dp : tf_defined_phase_t, add_phase :  bool, new_phase_index : uint) : uint is {
        
        if tf_all_phases.first_index(it == dp.defined_phase) != UNDEF {
            return new_phase_index;
        };
        var phase_index: uint;
        phase_index = tf_all_phases.first_index(it == dp.existing_phase);
        result = new_phase_index;
        
        if phase_index == UNDEF {
            // "anchor" phase not exitsing. maybe it is a user defined phase
            var anchor_phase := tf_all_defined_phases.first(it.defined_phase == dp.existing_phase);
            assert anchor_phase != NULL else 
              error ("Cannot place a phase ", dp.after ? " after " : " before ",
                     dp.existing_phase, " - such a phase does not exist");
            
            // place the anchor phase
            result = place_a_phase(anchor_phase, add_phase, new_phase_index);
            //  now can place the requested phase 
            phase_index = tf_all_phases.first_index(it == dp.existing_phase);
        };
        
        if dp.after then {
            phase_index += 1;
        };
        if add_phase {
            tf_all_phases.insert(phase_index,{dp.defined_phase});
        };
        var indx_in_list := all_values(tf_phase_t).first_index(it == dp.defined_phase) - 8;
        if tf_all_defined_timeouts.size() > result and 
          tf_all_defined_timeouts.size() > indx_in_list and
          indx_in_list >= 0 {  
            for each in sys.tf_domain_managers {
                it.insert_timeout(phase_index, tf_all_defined_timeouts[indx_in_list]);
            };
        };
        result += 1;
    };
    
    place_defined_phases() is {
        var new_phase_index : uint = 0;
        var add_phase : bool = FALSE;
        if global.tf_all_phases is empty {global.tf_add_pre_defined_phases()};

        if tf_all_phases.size() == 8 {
            // user defined phase not added
            add_phase = TRUE;
            tf_all_defined_phases = tf_all_defined_phases.reverse();
        } else {
            // user defiend phases added, check if need to add timeout
            if sys.tf_domain_managers.top().get_timeout_size() == tf_all_phases.size() {
                // also phase timeouts added
                return;
            };
        };

        for each (dp) in tf_all_defined_phases {
            new_phase_index =  place_a_phase(dp, add_phase, new_phase_index);
        
        };
    //    tf_all_defined_phases.clear();
    //    tf_all_defined_timeouts.clear();    
    };
};

                    
'>

<'
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
extend tf_domain_manager {
    connect_pointers() is also {
        var tr_cfg := get_unit().get_recording_config();
        tr_cfg.register_field_attribute("tf_domain_manager", 
                                        "domain");
        tr_cfg.register_callback_attribute("tf_domain_manager", 
                                        "called by rerun");
        #ifdef SPECMAN_VERSION_14_20_OR_LATER {
            tr_cfg.register_method_attribute("tf_domain_manager", 
                                            "phase_invocation_counter");
        }
        #else {
            tr_cfg.register_callback_attribute("tf_domain_manager", 
                                            "phase_invocation_counter");
        };
        tr_cfg.register_callback_attribute("tf_domain_manager", 
                                           "phase_timeout");

        #ifdef SPECMAN_VERSION_14_20_OR_LATER {
            tr_cfg.set_attribute_format("tf_domain_manager", "phase_invocation_counter", "%d");
        };
        
        tr_cfg.set_attribute_sampling("tf_domain_manager", 
                                      "domain",
                                      {INFO});
        tr_cfg.set_attribute_sampling("tf_domain_manager", 
                                      "called by rerun",
                                      {INFO});
        tr_cfg.set_attribute_sampling("tf_domain_manager", 
                                      "phase_invocation_counter",
                                      {INFO});
        tr_cfg.set_attribute_sampling("tf_domain_manager", 
                                      "phase_timeout",
                                      {INFO});
      
        // Set Overlap to TRUE - there can be many parallel registered threads
        tr_cfg.register_fiber_mapping("Register thread to ENV_SETUP", "Register thread to ENV_SETUP", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to INIT_DUT",  "Register thread to INIT_DUT", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to RESET",     "Register thread to RESET", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to INIT_DUT",  "Register thread to INIT_DUT", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to INIT_LINK", "Register thread to INIT_LINK", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to MAIN_TEST", "Register thread to MAIN_TEST", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to FINISH_TEST", "Register thread to FINISH_TEST", TRUE);
        tr_cfg.register_fiber_mapping("Register thread to POST_TEST", "Register thread to POST_TEST", TRUE);

        
        get_unit().assign_recording_config(tr_cfg);
    };   
    
    tr_get_attribute_value(inst: any_struct,
                           name: string): string is {
        var i := tf_phase_index(curr_phase);
        if name == "phase_timeout" {
            if ignore_timeout {
                result = "Ignored";
            } else {
                result = append(dec(sys.tf_time_pretty_print(phase_timeout[i], 
                                                         FALSE)));
            };
        };
        if name == "called by rerun" {
            result = curr_phase_called_by_rerun ? "Yes" : "No";
        };
        #ifndef SPECMAN_VERSION_14_20_OR_LATER {
            if name == "phase_invocation_counter" {
                result = append(dec(phase_invocation_counter[i]));
            };
        };
    };
    
    #ifdef SPECMAN_VERSION_14_20_OR_LATER {
        phase_invocation_counter(): int is {
            return phase_invocation_counter[tf_phase_index(curr_phase)];
        };
    };
};
}; // #ifdef SPECMAN_VERSION_11_10_OR_LATER 
'>
