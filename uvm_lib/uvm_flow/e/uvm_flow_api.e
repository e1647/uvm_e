## UVC MSI mode checksum: 665723349
/*-------------------------------------------------------------------------  
File name   : uvm_flow_api.e                               
Title       : UVM Flow
Project     : UVM e
Created     : 2016
Description : The UVM Flow is a methodology for connecting data consumers (e.g. - a checker)
            : to data providers ( - monitors).
            : The connection is done using hubs - each hub gets data from one or more monitors,
            : and broadcasts the data to none or more checkers.
            : For connecting your checker to a monitor, you should connect it to the relevant
            : hub.
            :
            : Data types defined in this package:  
            :
            : Hub:
            :-------
            : uvm_flow_hub contains one or more uvm_flow_item_hub
            :     That's the hub that monitors & checkers have to connect to
            : 
            : uvm_flow_hub api:
            :     connect_producer_monitor(producer : any_unit, connect_events : bool = FALSE) 
            :       Connect the producer unit to me
            :       If connect_events == TRUE, then connect also event ports named
            :        power_down_ep or reset_ep to event ports by these names in the hub 
            :
            :    connect_consumer_checker(consumer : any_unit,
            :                             connect_events : bool = FALSE) is {
            :       Connect the consumer unit to me
            :       If connect_events == TRUE, then connect also event ports named 
            :       power_down_ep or reset_ep to event ports by these names in the hub 
            :
            :    connect_producer_hub(p_hub : uvm_flow_hub,
                                      connect_events : bool = FALSE) is {
            :      Connect the producer hub p_hub, to me
            :
            : uvm_flow_item_hub is a unit containing one TLM interface_port
            :     This port broadcasts the data written to it (it is not a prodcuer nor
            :     consumer)
            :     The item_hub is used by the flow hub, not to be instantiated in the VE by
            :     itself.
            :
            : Checker:
            :----------
            : uvm_flow_checker 
            :      Can be used as a base type for defining checkers, contains predefined
            :      events, ports, and coverage definition and analysis
            :
            : uvm_flow_checker api:
            :   collect_cover_now()
            :      Collect coverage (procedurally, without events emission)
            : 
            :   print_coverage_info
            :      Print coverage information of the checker - lists all the coverage holes
            :   print_connections()
            :      Print the sources of the checker ports - the out-ports that are connected to
            :      the checker in-ports. Also print other consumer of same ports
            :   print_full_info()
            :      Call the abonve two methods
            :
            :  The checker can be connected to the hub, but using uvm_flow_checker is not 
            :  requisite for using the hub.
            :
            :
            : Macros:
            :--------
            : Defining a hub:
            :
            : uvm_create_flow_hub env1_hub using flow_data = <data type>, ...;
            :    defines a hub handling the requested types
            :   (the TLM ports, are of requested types) 
            : 
            : uvm_create_flow_hub <hub_name'name> using sub_hub[s] = <sub_hub'type>
            :    defines a hub handling same types as handled by the sub_hubs
            :    for reuse an scalability - the system level hub should handle same
            :    types as the sub-systems' hubs
            :
            : uvm_create_flow_checker packet_trans_checker using flow_data = <data type>, ...;
            :    defines a checker, containing ports hanlding the requested types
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
import uvm_flow_imp;


// Hub API

extend uvm_flow_hub {
    
   
    // connect_producer_monitor()
    // api
    // Connect the producer unit to me
    //
    // Search the producer for TLM out ports. 
    // For every such port that is of same type as one of the hub ports - connect them.
    // 
    // If connect_events == TRUE - 
    // search the producer for event ports named reset_ep or power_down_ep. 
    // If there are such event ports - connect them to the event ports in the hub.
 
      
    connect_producer_monitor(producer : any_unit, connect_events : bool = FALSE) is {
        connect_hub_to_ports(UVM_HUB_IS_CONSUMER, producer, connect_events);
    };

    // connect_consumer_checker()
    // api
    // Connect the consumer unit to me
    //
    // Search the consumer for TLM out ports.
    // For every such port that is of same type as one of the hub ports -
    // connect them
    // 
    // If connect_events == TRUE - 
    // search the consumer for event ports named reset_ep or power_down_ep. If there 
    // are such event ports - connect them to the event ports in the hub.
 
    connect_consumer_checker(consumer : any_unit, connect_events : bool = FALSE) is {
        connect_hub_to_ports(UVM_HUB_IS_PRODUCER,  consumer, connect_events);
    };
    
    // connect_producer_hub()
    // api
    // Connect the p_hub to me, p_hub is producer
    
    connect_producer_hub(p_hub : uvm_flow_hub, connect_events : bool = FALSE) is {
        connect_hub_to_hub (p_hub, connect_events);
    };
};
'>



// Checker

<'
extend uvm_flow_checker {
    
    // Coverage collected proceduarlly
    collect_cover_now() is {
        covers.sample_cg("uvm_flow_checker.cover_flow", me);
    };
    
    cover cover_flow using per_unit_instance is {
        item flow_end_reason;
    };

    
    // print_full_info()
    //
    // Print information about the checker - coverage, and the sources of its ports -
    // the out-ports that are connected to the checker in-ports
    print_full_info() is {
        out("\n Printing information of ", me.e_path());
        print_connections();
        print_coverage_info();
    };
    
    print_connections() is {
        var checker_providers := get_connections(TRUE);
        out("\nChecker ", me, " getting input from:");
        for each in checker_providers {
            out( "    ", it.get_provider_unit(), ".", it.get_port_name());
        };
        
        var other_consumers := get_connections(FALSE);
        out("\nOther flows using same data:");
        for each in other_consumers {
            out( "    ", it.get_provider_unit(), ".", it.get_port_name());
        };
    };
    
    
    print_coverage_info() is {
        
        set_current(me);
        out();
        out("\nCoverage information:");
        cover_info = new;
        
        var num_items := cover_info.scan_cover("*uvm_flow_checker.*.*");

        out();
    };

};

'>



// Macros

<'
define <uvm_flow_define_hub'statement> "uvm_create_flow_hub <hub_name'name> using flow_data = <data_type'name>,..." as computed {
    var l : list of string;
    
    l.add(append("unit ",  <hub_name'name>, " like uvm_flow_hub {"));
    for each in <data_type'names> {
        l.add(append(it, "_hub :  uvm_flow_item_hub of ", it, " is instance;"));
    };
    l.add("};");
    
    result = str_join(l,"");
};

define <uvm_flow_define_system_hub'statement> "uvm_create_flow_hub <hub_name'name> using sub_hub[s] = <sub_hub'type>,..." as computed {
    var l : list of string;
    var sub_hub_rf : rf_type;
    var sub_hub_fields : list of rf_field;
    var port_hub_item_type : rf_type;
    var types_names : list of string;
    var def_string : string;
    
    
    for each in <sub_hub'types> {
        
        sub_hub_rf = rf_manager.get_type_by_name(append(it));
                
        if sub_hub_rf is a rf_struct (hrf) {
            
            sub_hub_fields = hrf.get_declared_fields().all(it.get_type() is a rf_template_instance);    
            
            for each in sub_hub_fields {
                if it.get_type() is a rf_template_instance (ti) {
                    port_hub_item_type = ti.get_template_parameters().top();
                    if not types_names.has(it == port_hub_item_type.get_name()) {
                        types_names.add( port_hub_item_type.get_name());
                    };
                };
            };
            
        };
    };
    
    //to do - add nicer check, give error message
    assert types_names is not empty else
      error("Cannot create system hub ", <hub_name'name>, 
            " seems that there are no ports in provided sub hubs " );
    def_string = append("uvm_create_flow_hub ", <hub_name'name>, " using flow_data = ");
    for i from 0 to types_names.size()-2 {
        def_string = append(def_string, types_names[i], ",");
    };
    def_string = append(def_string, types_names.top(),";");
    
    l.add(def_string);
  
    result = str_join(l,"");
};
'>
