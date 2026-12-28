## UVC MSI mode checksum: 956341435
// ----------------------------------------------------------------------------
// File name   :  uvm_base_class.e
// 
// Title       :  Base object for evc units
// 
// Project     :  uvm base class
// 
// Developers  :  Yoav Lurie
// 
// Created     :  JUL-2008
// 
// Description :  Declerations of base class objects and main units / structs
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


<'

type uvm_active_passive_t: [ACTIVE,PASSIVE];

// Base unit for uvm
unit uvm_base_unit {
};

/////////////////////////////////////////////////////////////
// Agent units

// Signal map of an agent
unit uvm_signal_map like uvm_base_unit {
};

// Config unit of an agent
unit uvm_agent_config like uvm_base_unit {
}; 

// Collector unit of an agent
unit uvm_collector like uvm_base_unit {
}; 

// Monitor unit of an agent
unit uvm_monitor like uvm_base_unit { 
}; 

// Bfm unit of an agent
unit uvm_bfm like uvm_base_unit {   
};

// Agent unit
unit uvm_agent like uvm_base_unit {
    const active_passive: uvm_active_passive_t;  
    
#ifdef SPECMAN_VERSION_14_10_OR_LATER {
    // this works only with intelligen
    IF_USING_GEN(IntelliGen) {
        keep soft uvm_config_get(agent());
        keep soft uvm_config_get(hdl_path());
    };
};
}; 

/////////////////////////////////////////////////////////////
// Env units

unit uvm_env like any_env {
#ifdef SPECMAN_VERSION_14_10_OR_LATER {
    // this works only with intelligen
    IF_USING_GEN(IntelliGen) {
        keep soft uvm_config_get(agent());
        keep soft uvm_config_get(hdl_path());
    };
};
};

unit uvm_env_config {
};

/////////////////////////////////////////////////////////////
// Config struct

struct uvm_config_params {
    assign_field(field_name : string, field_value : untyped) is {
        //out("uvm_configure is used in old mode. We recommend switching to ",
        //    "the new mode, enabling configuration of all fields types.\n",
        //    "Prior loading uvm_e_top, define UVM_CONFIG_ALL_TYPES" );
        var rfs : rf_struct;
        var rff : rf_field;
        rfs = rf_manager.get_exact_subtype_of_instance(me);
        rff = rfs.get_field(field_name);
        check that rff != NULL else
          dut_error("Trying to config a non exsiting field - ", field_name);
        rff.set_value_unsafe(me, field_value);
    };
};


// Temporary, for those using the _s
struct uvm_config_params_s like uvm_config_params {
};
'>
