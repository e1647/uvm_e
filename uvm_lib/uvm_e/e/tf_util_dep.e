## UVC MSI mode checksum: 1470026898
/*-------------------------------------------------------------------------  
File name   : tf_util_dep.e
Title       : Tesflow Phases 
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

'>


Directed graph implementation - nodes are domain-phase pairs

<'

package struct tf_node {
    package const !phase: tf_phase_t;
    package const !domain: tf_domain_t;
};

package struct tf_edge {
    package const !dep: tf_node;
    package const !cond: tf_node;
};

extend global {
    package !tf_graph_V: list of tf_node;
    package !tf_graph_E: list of tf_edge;
};

extend sys {    
    package tf_get_node(domain: tf_domain_t, phase: tf_phase_t): tf_node is {
        result = tf_graph_V.first(it.domain == domain and it.phase == phase);
        if result == NULL {
            result = new tf_node with { 
                it.domain = domain; 
                it.phase = phase;
            };
            tf_graph_V.add(result);
        };
    };
    
    package tf_get_dep_edges(dep_domain: tf_domain_t, 
                             dep_phase: tf_phase_t): list of tf_edge is {
        return tf_graph_E.all(it.dep.domain == dep_domain and 
                              it.dep.phase == dep_phase);
    };
  
    package tf_get_all_dep_edges(dep_domain: tf_domain_t): list of tf_edge is {
        return tf_graph_E.all(it.dep.domain == dep_domain);
    };
    
    // tf_add_dependency
    // dep_domain will non proceed from dep_phase 
    // before cond_domain is done with cond_phase
    tf_add_dependency(dep_domain: tf_domain_t, dep_phase: tf_phase_t, 
                      cond_domain: tf_domain_t, cond_phase: tf_phase_t) is {
        if not tf_graph_E.has(it.dep.domain == dep_domain and 
                              it.dep.phase == dep_phase and
                              it.cond.domain == cond_domain and 
                              it.cond.phase == cond_phase) {
            tf_graph_E.add(new tf_edge with { 
                           it.dep = tf_get_node(dep_domain,dep_phase);
                           it.cond = tf_get_node(cond_domain,cond_phase); 
            });
        };
    };
    
    // tf_add_mut_dependency 
    // all of the domain join at end of phase
    // none will proceed to next phase, before all domain are done
    // with their activities to this phase
    tf_add_mut_dependency(domains: list of tf_domain_t, phase: tf_phase_t) is {
        for each (dep) in domains do {
            for each (cond) in domains do {
                if dep != cond {
                    tf_add_dependency(dep,phase,cond,phase);
                };
            };
        };
    };
    
    // tf_add_group_dependency 
    // all of the domains are mutually dependant on all phases -
    // will proceed to a phase only after all domains are done
    // with their activities to of current phase
    tf_add_group_dependency(domains: list of tf_domain_t) is {
        for each (tf_p) in all_values(tf_phase_t) do {
            tf_add_mut_dependency(domains, tf_p);
        };
    };

};

'>


Cross-domain synchronization mechanism

<'

extend tf_domain_manager {
    
    private !shift_objection_counter: int;
    private event curr_phase_shift;

    raise_phase_shift_objection(phase: tf_phase_t) is {
        shift_objection_counter += 1;
        messagef(HIGH,"%s raise shift objection to %d\n",
                 domain,shift_objection_counter);
    };
    
    drop_phase_shift_objection(phase: tf_phase_t) is {
        assert shift_objection_counter > 0;
        shift_objection_counter -= 1;
        messagef(HIGH,"%s drop shift objection to %d\n",
                 domain,shift_objection_counter);
        if shift_objection_counter == 0 {
            emit curr_phase_shift;
        };
    };
    
    private !dependents: list of tf_edge;
        
    release_dependents(phase: tf_phase_t) is {
        var new_dependents: list of tf_edge;
        for each in dependents do {
            if it.cond.phase == phase {
                sys.tf_get_domain_mgr_of(it.dep.domain).drop_phase_shift_objection(it.dep.phase);
            } else {
                new_dependents.add(it);
            };
        };
        dependents = new_dependents; // clean released dependents
    };
    
    wait_on_dependencies(phase: tf_phase_t) @sys.any is {
        var activated_dep: bool;
        for each in sys.tf_get_dep_edges(me.domain,phase) do {
            
            var cond_domain: tf_domain_manager = 
              sys.tf_get_domain_mgr_of(it.cond.domain);
            
            if sys.tf_phase_before(cond_domain.get_current_phase(),
                                   it.cond.phase) or 
                (it.cond.phase == cond_domain.get_current_phase() and 
                not cond_domain.phase_execution_finished) {
                
                cond_domain.dependents.add(it);
                var cond_phase := it.cond.phase;
                
#ifndef SPECMAN_VERSION_11_10_OR_LATER {
                message(TESTFLOW, HIGH, append( 
                    " Domain ", domain, " waiting for domain ",
                    cond_domain.domain, " to finish ",
                    cond_phase, " phase"));
};
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
                msg_info(TESTFLOW, HIGH, 
                         append("Waiting for domain ", cond_domain.domain, 
                                " to finish ", cond_phase, " phase"), me) {
                    it.body_text = " "};
};                
                raise_phase_shift_objection(phase);
                activated_dep = TRUE;
            };
        };
        if activated_dep {
            sync consume(@curr_phase_shift);
        };
    };
};

'>
