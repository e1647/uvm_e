## UVC MSI mode checksum: 150169081
/*-------------------------------------------------------------------------  
File name   : tf_util_commands.e
Title       : Tesflow Phases Commands 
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

extend global {
    tf_trace_pending   : list of tf_domain_t;
    tf_asked_thread    : bool;
    tf_set_trace(status_on   : bool, 
                 thread      : bool = FALSE, 
                 transaction : bool = FALSE) is {
                
        if sys.tf_get_domain_mgr_of(DEFAULT) != NULL {
            var tags : list of message_tag;
            if (status_on == TRUE or (thread == FALSE)) {
                tags.add(TESTFLOW);
            };
            if (thread or tf_asked_thread or (status_on == FALSE)) {
                tags.add(TESTFLOW_THREAD);
            };
                    
            for each in tf_trace_pending do {
                if thread or tf_asked_thread {
                    sys.tf_get_domain_mgr_of(it).tracing_threads = status_on;
                };
                sys.tf_get_domain_mgr_of(it).logger.
                      set_actions(status_on?HIGH:NONE,tags,"*","...",replace);
                
                if transaction {
                    sys.tf_get_domain_mgr_of(it).logger.
                      set_trans(status_on.as_a(message_on_off));
                };
            };
            
            tf_trace_pending.clear();
            tf_asked_thread = FALSE;
        } else {
            tf_asked_thread = thread;
        };
    };
   
};

extend sys {
    post_generate() is also {
        global.tf_set_trace(TRUE, FALSE);
    };
};

struct unit_activity {
    name              : string; 
    container         : any_unit;
    running           : bool;
    running_threads   : list of string;
    running_phase_tcm : bool;
};

extend tf_domain_manager {
    /// logger: message_logger is instance;
    
    keep logger.tags == {TESTFLOW; TESTFLOW_THREAD};
    //post_generate() is also {    //    logger.set_format(none);
    //};

    short_name() : string is {
        result = append("Domain ", domain);
    };
    
    !phase_start_time : time;
    run_phase(phase: tf_phase_t): bool @sys.any is first {
        phase_start_time = sys.time;
    };
    
    show_domain(thread :bool = FALSE) is {
        var phase := get_current_phase();
        var time_to_timeout : time;
        
        var units_acts      : list (key: name) of unit_activity;
        var seqs_acts       : list (key: name) of unit_activity;
        var unit_act        : unit_activity;
        var zombie_thread   : bool = FALSE; 
        var zombie_info     : string;
        var tcm_name        : string;
        var struct_name     : string;
        var other_threads   : list (key: name) of unit_activity; 
        var other_seqs      : list (key: name) of unit_activity;
        var run_unit        : any_unit;
        var t_message       : string;
        var all_activities  : list of phase_activity;
          
        // Prepare a list of all blocking threads and blocking units
        if thread {
            // all threads
            all_activities = 
              running_activities.all(TRUE);
        } else {
            // just blockign activities
            all_activities = 
              running_activities.all(.end_phase == phase and .blocking == TRUE);
        };
        
        for each (u) in get_domain_units() do {
            units_acts.add(new unit_activity with {
                .name = u.e_path();
                .container = u;
                .running = FALSE;
                .running_phase_tcm = FALSE;
            });
          
            if u is a any_sequence_driver {
                seqs_acts.add(new unit_activity with {
                    .name = append(u.as_a(any_sequence_driver));
                    .container = u;
                    .running = FALSE;
                    .running_phase_tcm = FALSE;
                });
            };
        };
        
        for each (th) in all_activities {
                
            t_message = "";
                
            if th is a phase_thread (pt) {
                scheduler.get_thread_name_by_handle(pt.handle, tcm_name,
                                                    struct_name );
                
                run_unit = pt.running_struct.get_unit();
                
                assert pt.running_struct != NULL else
                  error("phase thread with no running_struct ",
                        pt);
                    
                        
                // if containing unit is in list - 
                // add to its activities info
                unit_act = units_acts.key(run_unit.e_path());
                
                // if not - create a new unit-activities-info, and add
                // to the list of "activities started from other units"
                if unit_act == NULL then {
                    
                    unit_act = other_threads.key(run_unit.e_path());
                    if unit_act == NULL then {
                        unit_act = new unit_activity with {
                            .name = run_unit.e_path();
                            .container = run_unit;
                            .running = TRUE;
                            .running_phase_tcm = FALSE;
                        };
                        
                        other_threads.add(unit_act);
                    };
                };                    
                    
                    
                // no thread? Zombie. registered but does not exit
                if tcm_name ~ "" {
                    zombie_thread = TRUE;
                    if pt.blocking_method != NULL {
                        zombie_info = append(zombie_info,  
                                             "\n     The blocking thread ",
                                             "last extension at line ",
                                             pt.blocking_method.get_source_line_num(),
                                             " in @",
                                             pt.blocking_method.get_module().get_name(),
                                             "\n");
                    };
                    zombie_info = append(zombie_info, 
                                         "\n     The thread registered by ",
                                         pt.running_struct,
                                         " in phase ", pt.start_phase,  
                                         ";\n     registered to ", 
                                         pt.end_phase);
                    unit_act.running = TRUE;
                    unit_act.running_threads.add(
                        append("unknown thread. See note below"));
                    
                } else {
                    // update unit activities info struct with thread details
                    unit_act.running = TRUE;
                        
                    if tcm_name == "tf_phase_wrapper" {  
                        t_message = append("The phase TCM - ");
                        tcm_name = append("tf_", 
                                          str_lower(phase.to_string()));
                        unit_act.running_phase_tcm = TRUE;
                    };
                    
                    t_message = append(t_message, tcm_name, "()");
                    
                    if pt.blocking_method != NULL {
                        t_message = append(t_message,   "; last extended at line ",
                                           pt.blocking_method.get_source_line_num(),
                                           " in @",
                                           pt.blocking_method.get_module().get_name());
                    };
                    unit_act.running_threads.add(t_message);
                };
            }; // if th is a phase_thread 
        
            if th is a phase_sequence (ps) {
                struct_name = append(ps.seq.get_driver());
            
                // Either locate the sequence driver in one of the lists,
                // or create new entry for it
                unit_act = seqs_acts.key(struct_name);
                if unit_act == NULL {
                    unit_act = other_seqs.key(struct_name);
                    if unit_act == NULL {
                        unit_act = new unit_activity with {
                            .name = append(struct_name);
                            .container = ps.seq.get_driver();
                            .running = TRUE;
                            .running_phase_tcm = FALSE;
                        };        
                        other_seqs.add(unit_act);  
                    };
                };
                
                if ps.seq.to_string() ~ ("MAIN...") {
                    t_message = append("The phase sequence - ");
                };
                
                t_message = append(t_message, ps.seq.to_string());
                
                if ps.blocking_method != NULL {
                    t_message = append(t_message, "; last extended at line ",
                                       ps.blocking_method.get_source_line_num(), " in @",
                                       ps.blocking_method.get_module().get_name()); 
                };
                
                unit_act.running_threads.add(t_message);
            }; // if th is a phase_thread
            
        }; // for each (th) in all_activities
        
        if thread {
            // print all threads
            
            out(vt.text_style(RED, append("\nDomain ", domain)));
            outf("==================\n");
            outf("Current phase: %s \n\n", phase);
            
            var threads : list of string;     
            
          
            for each (u) in get_domain_units() do {
                for each in units_acts[index].running_threads {
                    threads.add(append( u, " ", it));  
                };   
            };
            
            for each (c) in other_threads {
                for each in c.running_threads {
                    threads.add(append(c, " ", it));  
                };    
            };
            
            if threads is not empty {
                out("Threads: ");
                out("=======");
                for each in threads {out(it)};
            };
            
            threads.clear();
            
            
            for each (sd) in seqs_acts {
                
                for each in sd.running_threads {
                    threads.add(append(sd, " ", it));  
                };
            };
            
            for each (sd) in other_seqs {
                for each in sd.running_threads {
                    threads.add(append(sd, " ", it));  
                };
            };    
            if threads is not empty {
                out("\nSequences:");
                out("=========");    
                for each in threads {out(it)};
            };
            
            return;
        };
        
       
        out(vt.text_style(RED, append("\nDomain ", domain)));
        outf("==================\n");
        outf("Current phase: %s %s%s\n",
             (phase_execution_finished() ? "finished" :
              "running"),
             phase,
             current_phase_called_by_rerun() ? " (called by rerun)" :
               "");
        
        // timeout 
        if not phase_execution_finished() {
            if ignore_timeout then {
                out("Ignoring timeout");
            } else {
                time_to_timeout = phase_start_time + get_timer_value(phase) 
                                  - sys.time;
                  
                out("Timeout value - ",
                    sys.tf_time_pretty_print(get_timer_value(phase), TRUE),
                    ", time to timeout - ",
                    time_to_timeout > 0 ? append("~", 
                                                 sys.tf_time_pretty_print( 
                                                     time_to_timeout, FALSE))
                                        : "0",
                      "\n");
            };
        };
        
             
        // domain waiting to other domains
        var dep_domain_mgr : tf_domain_manager;
        for each (d) in sys.tf_get_dep_edges(domain, phase) {
            dep_domain_mgr = 
              sys.tf_domain_managers.first(it.domain == d.cond.domain);
            if dep_domain_mgr.get_current_phase().as_a(int) <=
              d.cond.phase.as_a(int) and
              not dep_domain_mgr.phase_execution_finished() then {
                out("Waiting for ", d.cond.domain, 
                    " to finish ", d.cond.phase);
            };
        };
        
        outf("\nAll domain units:\n\n");
        if get_domain_units() is empty {
            out("   no units in this domain ");  
        };
        
        for each in get_domain_units() do {
            if units_acts[index].running {
                outf("   %d. %30s    running blocking threads:\n", 
                     index+1, it  );
            } else {
                outf("   %d. %30s    no registered blocking threads \n",
                     index+1, it  );
            };
            for each in units_acts[index].running_threads {
                out("            ", it  );  
            };
        };

        
        
        outf("\nAll domain sequence drivers:\n\n");
        if seqs_acts is empty {
            out("   no sequence drivers in this domain ");  
        };
        
        for each (sd) in seqs_acts {
            if sd.running_threads is empty {
                outf("   %d. %30s   no registered blocking sequences \n", 
                     index+1, sd.container  );
            } else {
                outf("   %d. %30s   registered blocking sequences:\n", 
                     index+1, sd.container );
                for each in sd.running_threads {
                    out("            ", it  );  
                };
            };
        };
        
        
        if other_seqs is not empty {
            out("\nBlocking sequences registered by seq-er outside of the domain:\n");
            for each (sd) in other_seqs {
                outf("   %d. %30s   registered blocking sequences:\n", 
                     index+1, sd.container );
                for each in sd.running_threads {
                    out("            ", it );  
                };
            };
        };
        if other_threads is not empty {
            out("\nBlocking threads registered by units outside of the domain:\n");
            for each in other_threads {
                outf("   %d. %30s    running blocking threads:\n", 
                     index+1, it.container  );
                for each in other_threads[index].running_threads {
                    out("            ", it  );  
                };    
            };
        };
        
        
        // new info since prev version:
        // Assume thread finished but not unregistered
        if zombie_thread then {
            warning( //vt.text_style(RED, "\n*** NOTE:"),
                "\n     The domain is waiting for a blocking thread that ",
                "is not running.",
                "\n     Could be a programming error of a thread",
                " that did not unregister",
                "\n     itself when it ended.\n",
                zombie_info); 
    
        };
        
    };

    
    
    show_dependencies() is {
        outf("\nDomain %s Dependencies\n", domain);
        outf("===================================\n");
        
        for each (de) in sys.tf_get_all_dep_edges(me.domain) {
            out("End of phase ", de.dep.phase, " depends on ", 
                de.cond.domain, " finishing phase ", de.cond.phase);
        };
    };
};


'>


<'
// The commands
//-------------


define <tf_trace'command> "trace testflow -domain[s][ ]=[ ]<name>[ ][ (<TRN>-trans)][ (<STATUS>on|off)]" as computed {
    if <name> != "all" {
        global.tf_trace_pending.add(<name>.as_a(tf_domain_t));
    } else {
        global.tf_trace_pending = all_values(tf_domain_t);
    };
    global.tf_set_trace(<STATUS> != "off", FALSE, <TRN> == "-trans");
};

define <tf_trace_th'command> "trace testflow -domain[s][ ]=[ ]<name>[ ]-thread[s][[ ](<TRN>-trans)][ (<STATUS>on|off)]" as computed {
    if <name> != "all" {
        global.tf_trace_pending.add(<name>.as_a(tf_domain_t));
    } else {
        global.tf_trace_pending = all_values(tf_domain_t);
    };
    global.tf_set_trace(<STATUS> != "off", TRUE, <TRN> == "-trans");
};

// deprecated - for backward compatibility
define <tf_trace_short1'command> "trace testflow <name>[ (<STATUS>on|off)]" as {
	trace testflow -domain = <name> <STATUS>;
};

define <tf_trace_short2'command> "trace testflow[ (<STATUS>on|off)]" as {
	trace testflow -domains = all <STATUS>;
};
define <tf_trace_short2_th'command> "trace testflow -thread[s][ ][ (<STATUS>on|off)]" as {
	trace testflow -domains = all -thread <STATUS>;
};

define <tf_show'command> "show[ ][testflow[ ]] domain[s][ <name>,...]" as computed {
    if sys.tf_get_domain_mgr_of(DEFAULT) == NULL {
       error("No domains generated at this stage");
    };
    var show_domains: list of tf_domain_t;
    
    if <names>.is_empty() {
        show_domains = all_values(tf_domain_t);
    } else {
        for each in <names> do {
            show_domains.add(it.as_a(tf_domain_t));
        };
    };
    for each (d) in show_domains do {
        var mgr: tf_domain_manager = sys.tf_get_domain_mgr_of(d);
        mgr.show_domain();
    };
};

 
define <tf_show_thread'command> "show testflow -domain[s][ ]=[ ]<name>[ ]thread[s]" as computed {
    if sys.tf_get_domain_mgr_of(DEFAULT) == NULL {
       error("No domains generated at this stage");
    };
    var show_domains: list of tf_domain_t;
    
    if <name> == "all" {
        show_domains = all_values(tf_domain_t);
    } else {
        show_domains.add(<name>.as_a(tf_domain_t));
    };
    for each (d) in show_domains do {
        var mgr: tf_domain_manager = sys.tf_get_domain_mgr_of(d);
        mgr.show_domain(TRUE);
    };
};

define <tf_show_thread_all'command> "show testflow thread[s]" as computed {
    if sys.tf_get_domain_mgr_of(DEFAULT) == NULL {
       error("No domains generated at this stage");
    };
    var show_domains: list of tf_domain_t;
    
    show_domains = all_values(tf_domain_t);
    
    for each (d) in show_domains do {
        var mgr: tf_domain_manager = sys.tf_get_domain_mgr_of(d);
        mgr.show_domain(TRUE);
    };
};


define <tf_show_dep'command> "show[ ][testflow[ ]] dep[end[encies]][ <name>,...]" as computed {
    if sys.tf_get_domain_mgr_of(DEFAULT) == NULL {
       error("No domains generated at this stage");
    };
    var show_domains: list of tf_domain_t;
    
    if <names>.is_empty() {
        show_domains = all_values(tf_domain_t);
    } else {
        for each in <names> do {
            show_domains.add(it.as_a(tf_domain_t));
        };
    };
    for each (d) in show_domains do {
        var mgr: tf_domain_manager = sys.tf_get_domain_mgr_of(d);
        mgr.show_dependencies();
    };
};
'>
