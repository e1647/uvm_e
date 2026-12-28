## UVC MSI mode checksum: 1983720234
<'
// ----------------------------------------------------------------------------
// File name   :  analysis_fan_out.e
// 
// Title       :  interface port fan out enabler
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  8.2 supplement to support fan out (one to many) of 
//                interface analysis ports
// 
// Notes       :
// ----------------------------------------------------------------------------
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
// ----------------------------------------------------------------------------
extend port_wrapper_s {

    detect_topology() is only {
        if port_set_organizer == NULL then {
            var add_bound_ports: list of port_wrapper_s;
            var match_bound_ports: list of port_wrapper_s;
            var out_port: any_port;
            var virtual_scbds: list of uvm_virtual_scbd;
            
            for each in sys.get_extended_in_port_set(analysis_port) do {
                var add_pw: port_wrapper_s = sys.get_add_pw_from_ap(it);
                var match_pw: port_wrapper_s = sys.get_match_pw_from_ap(it);
                var virtual_pw: port_wrapper_s = sys.get_virtual_pw_from_ap(it);
                out_port = it.direction() == out ? it : out_port; 
                if add_pw!=NULL {
                    add_bound_ports.add(add_pw);
                } else if match_pw!=NULL {
                    match_bound_ports.add(match_pw);
                } else if virtual_pw != NULL {
                    virtual_scbds.add(virtual_pw.scbd.as_a(uvm_virtual_scbd));
                    match_bound_ports.add(virtual_pw);                    
                };
            };
            port_set_organizer = new;
            for each in add_bound_ports {
                .port_set_organizer = port_set_organizer;
            };
            for each in match_bound_ports {
                .port_set_organizer = port_set_organizer;
            };
            port_set_organizer.virtual_scbds = virtual_scbds;
            port_set_organizer.add_port_wrappers = add_bound_ports;
            port_set_organizer.match_port_wrappers = match_bound_ports;
            port_set_organizer.out_port = out_port;
            port_set_organizer.port_count = add_bound_ports.size() + match_bound_ports.size();
            port_set_organizer.prepare()
        };
    };
};

unit fan_out_base_u {
    get_out_ports(): list of any_port is undefined;
    get_in_port(): any_port is undefined;
};

template unit analysis_fan_out_u of <type> like fan_out_base_u {
    const degree: int; // number of output ports
    keep degree == out_ports.size();
    out_ports: list of out interface_port of tlm_analysis of <type> is instance;
    
    get_out_ports(): list of any_port is {
        for each in out_ports {
            result.add(it);
        };
    };
    in_port: in interface_port of tlm_analysis of <type> is instance;
    
    get_in_port(): any_port is {
        return in_port;
    };
    
    write(ta: <type>) is  {
        for each in out_ports {
            it$.write(ta);
        };
    };
    
    private !curr_index: int;
    
    connect(p: in interface_port of tlm_analysis of <type>) is {
        if curr_index >= degree {
            error("Trying to connect too many in ports to ",me);
        };
        do_bind(p,out_ports[curr_index]);
        curr_index += 1;
    };
};

extend sys {
    get_extended_in_port_set(p: any_port): list of any_port is {
        assert p.direction() == in;
        for each (bp) in p.get_bound_set() {
            if bp.direction() == in {
                result.add(bp);
                continue;
            };
            var fou: fan_out_base_u = bp.try_enclosing_unit(fan_out_base_u);
            if fou == NULL {
                continue;
            };
            for each in fou.get_in_port().get_bound_set() {
                if it.direction() == out then {
                    result.add(it);
                };
            };
            for each (other) in fou.get_out_ports() {
                if other != bp {
                    for each in other.get_bound_set() {
                        if it.direction() == in {
                            result.add(it);
                        };
                    };
                };
            };
        };
    };
};


define <sb_bind'struct_member> "keep sb_bind [<unit_ref'any>.]<source_port'name> <drain_port'any>" as {
    keep <unit_ref'any>.dummy_field_<source_port'name> == <unit_ref'any>.increment_degree_<source_port'name>();
    connect_ports() is also{
        <unit_ref'any>.<source_port'name>_fo.connect(<drain_port'any>);
    };
};
    
define <fan_out'statement> "port_fan_out <unit'name>.<port'name> of <type>" as {
    extend <unit'name> {
        !<port'name>_fo_degree: uint;
        <port'name>_fo: analysis_fan_out_u of <type> is instance;
        dummy_field_<port'name>: bool;
        dummy_func_<port'name>(dummy_field: bool): uint is {result = <port'name>_fo_degree};
        keep <port'name>_fo.out_ports.size() == dummy_func_<port'name>(dummy_field_<port'name>);
        keep bind(<port'name>_fo.in_port,<port'name>);
        increment_degree_<port'name>():bool is {
            <port'name>_fo_degree += 1;
            return TRUE;
        };
    };
};

'>        
