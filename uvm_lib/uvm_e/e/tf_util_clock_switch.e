## UVC MSI mode checksum: 2464212204
/*-------------------------------------------------------------------------  
File name   : tf_util_clock_switch.e
Title       : Tesflow Phases Clocks Switch
Project     : UVM-AOP
Created     : 2008
Description : Defining diferent clocks to different phases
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
import tf_util_top;

extend message_tag: [TF_CLOCK_SWITCH]; 

struct phase_clock_couple {
    phase: tf_phase_t;
    phase_clock: string;
};

// this macro creates a list of events that drive tf_phase_clock in their 
// respective phases. some phases are not mentioned it will fill the 
// unmentioned phases with the last declared event


// this is to support old syntax [yl] 22-6-09
define <old_clock_switch_scheme'struct_member> 
    "CLOCK_SWITCH_SCHEME <any>" as {
    tf_clock_switch_scheme <any>;
};
// new syntax [yl] 22-6-09
define <clock_switch_scheme'struct_member> 
    "tf_clock_switch_scheme {<tf_phase_t'type>;...} {<event_name'name>;...}" 
    as computed {
    // in this part the couples of phase and event are computed. unmentioned 
    // phases are complemented
    var phase_clock_couples: list of phase_clock_couple;
    // prepare the empty list
    phase_clock_couples.resize(all_values(tf_phase_t).size());
    // fill the list with only test_phase names
    for each in phase_clock_couples do {
        phase_clock_couples[index] = new;
        phase_clock_couples[index].phase = index.as_a(tf_phase_t);
        phase_clock_couples[index].phase_clock = "NOT ASSIGNED";
    };

    // search the phase list then approach the coressponding event list and 
    // extract the event
    for each (t) in <tf_phase_t'types> do {
        phase_clock_couples.all(.phase == t.as_a(tf_phase_t))[0].phase_clock = 
            <event_name'names>[index].as_a(string);
    };
    // make sure that phase 0 has a declared event
    assert (phase_clock_couples[0].phase_clock != "NOT ASSIGNED");
    // complete still not assigned phases with the event of the previous phase
    for i from 1 to all_values(tf_phase_t).size() - 1 do {
        if phase_clock_couples[i].phase_clock == "NOT ASSIGNED" then {
            phase_clock_couples[i].phase_clock = 
                phase_clock_couples[i - 1].phase_clock;
        };
    };
    
    // start building methods for all the created couples
    var clock_tcm_body: string;
    var all_clock_tcms: list of string;

    // local phase counter, encreased when a phase starts
    all_clock_tcms.add("tf_phase_counter : uint;");
    all_clock_tcms.add("keep tf_phase_counter == 0;");
    
    // general method body 
    clock_tcm_body = 
        str_join({"stop_the_clock = FALSE; while my_counter == tf_phase_counter {";
        "emit tf_phase_clock; wait [1]; }; };"},"");
    // struct fields for operation of the clock switch 
    all_clock_tcms.add("stop_the_clock:bool;");
    all_clock_tcms.add("!tf_testflow_current_phase: tf_phase_t;");

    // jump start the mechanism at beginning of test 
    all_clock_tcms.add("run() is also { run_the_clock()};");
    
    // create a big case statement to choose the right clock method
    all_clock_tcms.add("run_the_clock() is{"); 
    all_clock_tcms.add("message(TF_CLOCK_SWITCH,HIGH,\"run the clock for \",");
    all_clock_tcms.add("me,\" with phase \" ,tf_testflow_current_phase);");
    all_clock_tcms.add("case tf_testflow_current_phase{");
    
    // creating case branches to all values of phases  
    // call with current phase counter
    for each in all_values(tf_phase_t) do {
         all_clock_tcms.add(str_join({it.as_a(string);
                                      ":{start ";it.as_a(string);"_clock_tcm(tf_phase_counter);};"},""));
    };
    all_clock_tcms.add("};};");
    // the clock switch is connected to the start_phase method of the unit
    all_clock_tcms.add("tf_phase_started(phase: tf_phase_t) is first{");
    all_clock_tcms.add("message(TF_CLOCK_SWITCH,HIGH,\"clock_switch\");");
  
    all_clock_tcms.add("tf_phase_counter += 1;");
    all_clock_tcms.add("stop_the_clock = TRUE;");
    all_clock_tcms.add("tf_testflow_current_phase = phase;");
    all_clock_tcms.add("run_the_clock();};");
    // create the clocking tcms for each of the phases
    for each in all_values(tf_phase_t) do {
        var method_name: string;
        var method_sampling_event: string;
        method_name = it.as_a(string);
        method_sampling_event = phase_clock_couples[it.as_a(uint)].phase_clock;
        all_clock_tcms.add(str_join({method_name;"_clock_tcm(my_counter : uint) @";
            method_sampling_event;" is {"},""));
        all_clock_tcms.add(clock_tcm_body);
    };
   // out(str_join(all_clock_tcms,"\n"));  
    return appendf("%s",str_join(all_clock_tcms,""));
};

// this macro enables running any code that will terminate once the phase is 
// different from the list supplied.
define <run_in_phases'action> "RUN_IN_PHASES <exp> <block>" as {
            
    first of {
        <block>;
        {
            var domain_manager: tf_domain_manager;
            domain_manager = tf_get_domain_mgr();
            while TRUE {
                wait @domain_manager.new_phase_starting;
                if domain_manager.get_current_phase() not in <exp> {
                    break;
                };
            };
        };
    };
};


'>
