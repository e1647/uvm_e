## UVC MSI mode checksum: 2145576062
/*-------------------------------------------------------------------------  
File name   : uvm_flow_imp.e                               
Title       : UVM Flow
Project     : UVM e
Created     : 2016
Description : 
            :
Notes       :   
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2016 Cadence Design Systems, Inc.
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
package uvm_flow;

import uvm_flow_types.e;
'>




<'
    
template extend uvm_flow_item_hub of (<item'type>:struct)  {
    keep bind (data_ended, empty);

    write(item : <item'type>)   is {
    };
    
    // connect_producer()
    // Typically - the producer is either a port in a monitor or in another hub. 
    // Connect its port to the hub's port
    connect_producer( producer_port : interface_port of tlm_analysis of <item'type>) is {
        producer_port.connect(data_ended);
    };
    
    // connect_consumer() 
    // Typically - the consumer is either a port in a checker or in another hub. 
    // Connect its port to the hub's port
    connect_consumer( consumer_port : interface_imp of tlm_analysis of <item'type>) is {
        data_ended.connect(consumer_port);
    };
    

};



extend uvm_flow_hub {
    // by default, bind to empty
    keep soft bind(reset_ep, empty);    
    keep soft bind(power_down_ep, empty);
    
    // internal
    // method might be changed
    // goes over al the ports of the hubs. if find two ports of same type (same data item) - connect them
    private connect_hub_to_hub (p_hub : uvm_flow_hub, connect_events : bool = FALSE) is {
        var si             := rf_manager.get_struct_of_instance(p_hub);
        var item_hubs      := si.get_declared_fields().all(.get_type() is a rf_template_instance);
        var sorted_p_hubs  := item_hubs.sort(it.get_type().get_name()).reverse();
        var my_item_hubs   := 
          rf_manager.get_struct_of_instance(me).get_declared_fields().all(.get_type() is a rf_template_instance);
        var my_sorted_hubs := my_item_hubs.sort(it.get_type().get_name());
           
        var my_item_hub_field : rf_field;
        var port_field : rf_field;
        var item_hub_connect_method : rf_method;
        
        
        // connect data ports
        while my_sorted_hubs is not empty {
            my_item_hub_field = my_sorted_hubs.pop();
           
            for each (producer_item_hub_field) in sorted_p_hubs {
                if producer_item_hub_field.get_type() == my_item_hub_field.get_type() {
                    // get the connect methhod (its rf_method, not the actual method)
                    item_hub_connect_method = 
                      producer_item_hub_field.get_type().as_a(rf_struct).get_method("connect_consumer"); 
                    // the relevant item_hub producer, the hub held in the field
                    var producer_item_hub := producer_item_hub_field.get_value_unsafe(p_hub);
                    
                    // my item_hub, the consumer
                    var my_item_hub := my_item_hub_field.get_value_unsafe(me);
                    port_field =  my_item_hub_field.get_type().as_a(rf_struct).get_field("data_ended");
                    var port_val := port_field.get_value_unsafe(my_item_hub.unsafe_as_a(base_struct)); 
                    
                    // call the method of the producer item_hub
                    compute item_hub_connect_method.invoke_unsafe(producer_item_hub.unsafe_as_a(base_struct), 
                                                                  {port_val});
                    break;
                };
            };
        };
        
        
        // connect event ports
        // goes over the event ports, of the known events - power_down, reset - and connect them
        if connect_events {
            var all_events : list of string;
            all_events.add("power_down_ep");
            all_events.add("reset_ep");
            
            var my_event_port : event_port;
            var other_event_port : event_port;
        
            var my_ports   : list of rf_field =
              rf_manager.get_struct_of_instance(me).get_fields().all(.get_type() is a rf_event_port);
            var other_ports   : list of rf_field =
              rf_manager.get_struct_of_instance(p_hub).get_fields().all(.get_type() is a rf_event_port);
            var other_event_port_field : rf_field;
            
            for each (e) in all_events {
            
                my_event_port = my_ports.first(.get_name() == e).get_value_unsafe(me).unsafe_as_a(event_port);
                other_event_port_field = other_ports.first(.get_name() == e);
                if other_event_port_field != NULL {
                    other_event_port = other_event_port_field.get_value_unsafe(p_hub).unsafe_as_a(event_port);
                
                    if my_event_port != NULL and other_event_port != NULL {
                        do_bind(my_event_port, other_event_port);
                    };
                };
            };
        };
    };
    
    
    // Internal method
    // method might be changed
    // returns true if the port_field is of same type as the port in the item_hub
    private port_match_item_hub(port_field : rf_field, 
                                item_hub_item_type : rf_type ) : bool is {
        result = FALSE;
        var port_hub_item_type      : rf_type;

        if port_field.get_type() is a rf_interface_port (rp) {
            if rp.get_element_type() is a rf_template_instance (ri) {
                port_hub_item_type = ri.get_template_parameters().top();
                if port_hub_item_type == item_hub_item_type {
                    result = TRUE;
                };
            };
        };
        
    };
    
    // Internal method
    // method might be changed
    //
    // Go over the ports in the other_unit, and connect them to my (hub's) ports
    //
    // if direction == UVM_HUB_IS_PRODUCER - connect the hub out ports to the other_unit in ports
    // if direction == UVM_HUB_IS_CONSUMER - connect the hub in ports to the other_unit out ports
    //
    private connect_hub_to_ports (direction : uvm_flow_direction,
                                  other_unit : any_unit, 
                                  connect_events : bool ) is {  
        
        // get the ports of the other_unit
        var other_unit_rf_struct : rf_struct =
          rf_manager.get_struct_of_instance(other_unit);
        var other_unit_ports_rf : list of rf_field;
        
        if direction == UVM_HUB_IS_CONSUMER {
            // get all output ports of the other_unit
            other_unit_ports_rf =  
              other_unit_rf_struct.get_declared_fields().
              all(.get_type() is a rf_interface_port (rip) and rip.is_output());
        } else {
            // get all input ports of the other_unit
            other_unit_ports_rf =  
              other_unit_rf_struct.get_declared_fields().
              all(.get_type() is a rf_interface_port (rip) and rip.is_input());
        };
        
        other_unit_ports_rf = other_unit_ports_rf.sort(.get_type()).reverse();
                
        // get my item hubs 
        var my_item_hubs   :=
          rf_manager.get_struct_of_instance(me).get_declared_fields().all(.get_type() is a rf_template_instance);
        var my_sorted_hubs := my_item_hubs.sort(it.get_type());
        
        var my_item_hub_field       : rf_field;
        var port_field              : rf_field;
        var item_hub_connect_method : rf_method;
        var my_item_hub_item_type   : rf_type;

        
        // Connect the TLM ports
        // For each of the hub_items, go over all of the TLM ports in the other_unit. 
        // If they are fo same type - connect.
        
        while my_sorted_hubs is not empty {
            my_item_hub_field = my_sorted_hubs.pop();
            item_hub_connect_method = NULL;
            if my_item_hub_field.get_type() is a rf_template_instance (ti) {
                my_item_hub_item_type = ti.get_template_parameters().top();
            };
            
            // Go over the ports in the other_unit, until finds one of same type as
            // my_item_hub_item_type
            for each (other_unit_port_field) in other_unit_ports_rf {
                if port_match_item_hub(other_unit_port_field, my_item_hub_item_type) {    
                    
                    // Found a match, should call one of the connection methods, 
                    // according to the direction
                    if my_item_hub_field.get_type() is a rf_struct (hs) {
                        if direction == UVM_HUB_IS_CONSUMER {
                            item_hub_connect_method = hs.get_method("connect_producer");
                        } else {
                            item_hub_connect_method = hs.get_method("connect_consumer");
                        };
                    };
                    
                    if item_hub_connect_method != NULL {
                        // Call the conection method 
                        var my_item_hub_inst := my_item_hub_field.get_value_unsafe(me);
                        var other_unit_port_inst := other_unit_port_field.get_value_unsafe(other_unit);
                        compute item_hub_connect_method.invoke_unsafe(my_item_hub_inst.unsafe_as_a(base_struct),
                                                                      {other_unit_port_inst});
                    };
                    
                    break;
                }; // found matching port
            }; // for each producer ports
        }; // while still unconnected hubs
        
        
        
        // Connect the event ports
        // If the other_unit contains event ports named power_down_ep or reset_ep and 
        // connect the hub event ports
        
        if connect_events {
            // List of known event ports
            var all_events : list of string;
            all_events.add("power_down_ep");
            all_events.add("reset_ep");
            
            var my_event_port    : event_port;
            var other_event_port : event_port;
        
            var my_ports   : list of rf_field =
              rf_manager.get_struct_of_instance(me).get_fields().all(.get_type() is a rf_event_port);
            var other_ports   : list of rf_field =
              rf_manager.get_struct_of_instance(other_unit).get_fields().all(.get_type() is a rf_event_port);
            var other_event_port_field : rf_field;
            
            for each (e) in all_events {
            
                my_event_port =
                  my_ports.first(.get_name() == e).get_value_unsafe(me).unsafe_as_a(event_port);
                other_event_port_field = other_ports.first(.get_name() == e);
                if other_event_port_field != NULL {
                    other_event_port = 
                      other_event_port_field.get_value_unsafe(other_unit).unsafe_as_a(event_port);
                
                    if my_event_port != NULL and other_event_port != NULL {
                        do_bind(my_event_port, other_event_port);
                    };
                };
            };
        };
    }; // connect_producer_monitor   
};



'>


contains infomration of one port, that is data provider

<'
struct uvm_flow_producer_info {
    !provider_unit : any_struct;
    !port_name     : string;  
    
    get_provider_unit(): any_struct is {
        result = provider_unit;
    };
    
    get_port() : any_port is {
        /// tbd
    };
    
    get_port_name() : string is {
        result = port_name;
    };
};
'>


<'

extend uvm_flow_checker {
    static current_checker : uvm_flow_checker;
    static set_current(c : uvm_flow_checker) is {
        current_checker = c;
    };
    static get_current() : uvm_flow_checker is {
        result = current_checker;
    };
    is_current() : bool is {
        result = FALSE;
        if get_current() == me {
            result = TRUE;
        };
    };
    keep soft bind(reset_ep, empty);
    keep soft bind(power_down_ep, empty);
    
    update_end_reason(reason : uvm_flow_end_reason_t) is {
        flow_end_reason = reason;
    };
    
    keep soft flow_end_reason == NORMAL;
    on flow_aborted {
        update_end_reason( ABORTED);
        emit flow_ended;
    };
    on reset {
        update_end_reason( RESET);
        emit flow_ended;
    };
    on power_down {
        update_end_reason( POWER_DOWN);
        emit flow_ended;
    };
    
    // never to be emitted, only for the cover group
    event cover_flow; 
  
    
    //
    // check coverage
    //
    // Coverage analysis feature is under investigation, will propably change in future release
    //
    
    !cover_info : uvm_flow_cover_struct;
    
    
    // 
    // Coverage Closuer aids
    //
    
    
    // get_connections(get_providers : bool)
    //
    // 
    // if providers == TRUE - 
    //   list all monitors that provide the data/events to this checker
    // else
    //   list all other checkers that are consumers of same ports
    //
    get_connections(get_providers : bool) : list of uvm_flow_producer_info is {
        var my_struct : rf_struct =  
          rf_manager.get_struct_of_instance(me); 
        
        
        var my_tlm_ports : list of rf_field =
          my_struct.get_declared_fields().all(.get_type() is a rf_interface_port);

        var new_producer_info : uvm_flow_producer_info;
        
        // data items providers
        for each (tpf) in my_tlm_ports {
            if tpf.get_type() is a rf_port (rp) { 
                if rp.is_input() {
                    var producer_port := tpf.get_value_unsafe(me).unsafe_as_a(any_port);
                    if producer_port is a any_interface_port (aip) {
                        var inbound_ports := aip.get_inbound_set();
                        for each in inbound_ports {
                            var p := it.get_parent_unit();
                            var container_unit :=  p.get_parent_unit();
 
                            if container_unit is not a uvm_flow_hub {
                                // this port is in the real source, the monitor
                                if get_providers {
                                    new_producer_info = new with {
                                        .provider_unit = p;
                                        .port_name = tpf.get_name();
                                    };
                                    result.add(new_producer_info);
                                } else {
                                    // get the other checkers that are connected to this port
                                    if it is a any_interface_port (oaip) {
                                        var outbound_ports := oaip.get_outbound_set();
                                        for each (op) in outbound_ports {
                                            container_unit = op.get_parent_unit();
                                            if container_unit is not a uvm_flow_hub and
                                              container_unit is not a uvm_flow_base_item_hub and
                                              container_unit != me {
                                                new_producer_info = new with {
                                                    .provider_unit = container_unit;
                                                    .port_name = tpf.get_name();
                                                };
                                                result.add(new_producer_info);
                                            };
                                        };
                                    };
                                };
                            };
                        };
                    };
                };
            };
        };
        
        // events providers
        var my_event_ports :=  my_struct.get_fields().all(.get_type() is a rf_event_port);
        var containing_unit : any_unit;
        
        for each (e) in my_event_ports {
            var bound_set := e.get_value_unsafe(me).unsafe_as_a(event_port).get_bound_set();
            for each in bound_set {
                containing_unit = it.get_parent_unit();
                if get_providers {
                    if containing_unit is a uvm_flow_hub or 
                      containing_unit is a uvm_flow_checker or
                      containing_unit == me {
                        // ignore hubs and checkers
                    } else {
                        new_producer_info = new with {
                            .provider_unit = containing_unit;
                            .port_name = e.get_name();
                        };
                        result.add(new_producer_info);
                    };
                } else {
                    // show the checkers connected to same port
                    if  containing_unit is a uvm_flow_checker and
                      containing_unit != me {
                        new_producer_info = new with {
                            .provider_unit = containing_unit;
                            .port_name = e.get_name();
                        };
                        result.add(new_producer_info);
                    }; 
                };
            };
        };
        
    };
    
};


define <uvm_flow_define_checker'statement> "uvm_create_flow_checker <checker_name'name> using flow_data = <data_type'name>,..." as computed {
    var l : list of string;
    
    l.add(append("extend message_tag : [", str_upper(<checker_name'name>), "];"));
    l.add(append("type ", <checker_name'name>, "_flow_kind : [UNDEFINED];"));
    l.add(append("unit ",  <checker_name'name>, " like uvm_flow_checker {"));
    
    l.add(append());
    l.add(append("!cur_flow_kind : ", <checker_name'name>, "_flow_kind;"));
   
    
    l.add(append("update_cur_kind (val : ", <checker_name'name>, "_flow_kind ) is {"));
    l.add(append("cur_flow_kind  = val;"));
    l.add(append("};"));

    
    
    for each in <data_type'names> {
        l.add(append(it, "_ended_ip :  interface_imp of tlm_analysis of ", it, " using prefix=", 
                     it, "_ is instance;"));
        

        l.add(append("!cur_", it, ": ", it, ";"));
        l.add(append("event ", it, "_ended;"));
           
        l.add(append(it, "_write(", it, " : ", it, ") is {"));
        l.add(append("cur_", it, " = ", it, ";"));
        l.add(append("if automatic_events {"));
        l.add(append("emit ", it, "_ended;"));
        l.add(append("};"));

        l.add(append("};"));
        
    };
    l.add(append("cover cover_flow is also {"));
    l.add(append("item ", <checker_name'name>, "_flow_kind : ",  
                 <checker_name'name>, "_flow_kind  = cur_flow_kind using ignore = ",
                 <checker_name'name>, "_flow_kind == UNDEFINED"));
    l.add(append("};"));
      
    l.add(append("};"));
    
    result = str_join(l,"");
};

'>



Analyzing uvm_flow_checker coverage


<'

struct uvm_flow_cover_struct like user_cover_struct {
   
    cur_item             : string;
    cover_of_cur_checker : bool;
    
    start_instance() is also {
        var containing_unit := get_unit();
        
        if containing_unit is a uvm_flow_checker (fc) {
            if fc.is_current() {
                if instance_name ~ append("...", containing_unit.e_path()) {
                    cover_of_cur_checker = TRUE;
                } else {
                    cover_of_cur_checker = FALSE;
                };
            };
        };
    };
    
    start_item() is {
        if cover_of_cur_checker {
            cur_item = item_name;
            out();
        };
    };
    
    scan_bucket() is {
        if cover_of_cur_checker {
            if bucket_name != "UNDEFINED" {
                if count == 0 {
                    out(cur_item, " value ", bucket_name, " never sampled");
                };
            };
        };
        
        if count < item_at_least { 
            out(cur_item, " value ", bucket_name, " sampled only ", count, "  times ");
        };
    };
    
    end_item() is {
    };
};

'>
