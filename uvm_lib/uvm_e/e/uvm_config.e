## UVC MSI mode checksum: 148563236
/*-------------------------------------------------------------------------  
File name   : uvm_config.e
Title       : Configuration utilities
Project     : UVM
Created     : 2008
Description : 
Notes       : 
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2012 Cadence Design Systems, Inc.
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
import uvm_e/e/uvm_base_class.e;



// Creating the recommended structure:
//  VE component contains configuration unit
//  configuration unit contains configuration parameters struct
//  VE component implements get_config, returning current config parameters
define <uvm_config_structure_full'statement> "uvm_build_config <a_or_u'name> [a[n] <sub_type'exp> ]<component'name> <config_u'name> <config_s'name>"           as computed {
    
    var gened_code: list of string;

    gened_code.add("  "); 


    var cur_package_name : string;
    
    cur_package_name = rf_manager.get_user_modules().top().get_package().get_name();
   
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
    cur_package_name = get_current_module().get_package().get_name();
};
    // config unit
    // check if the config unit had been defined earlier in this package
    var rfcu := rf_manager.get_type_by_name(appendf("%s::%s",
                                                    cur_package_name,
                                                    <config_u'name>)); 
    
    
    if rfcu == NULL { 
        // no such unit, define it
        if <a_or_u'name> == "env" then {
            gened_code.add(append("unit ", <config_u'name>, 
                                  " like uvm_env_config {")); 
        } else {
            gened_code.add(append("unit ", <config_u'name>, 
                                  " like uvm_agent_config {")); 
        };
        gened_code.add(append("};")); 
    };
      
    // config struct
    // check if the config struct had been defined earlier in this package
    var rfcs := rf_manager.get_type_by_name(appendf("%s::%s",
                                                    cur_package_name,
                                                    <config_s'name>)); 
    if rfcs == NULL { 
        // no such struct, define it
        // config parameters struct
        gened_code.add(append("struct ", <config_s'name>, 
                              " like uvm_config_params {")); 
        gened_code.add(append("};")); 
    };
    
    
    var add_struct := TRUE;
    
    // check if the config unit already has a struct of the params struct. 
    // if not - need to add it
    if rfcu != NULL { 
        if rfcu is a rf_struct (rfs) {
            var fs := rfs.get_fields().first(.get_name() == "params");
            if fs != NULL {
                add_struct = FALSE;
            };
        };
    };
    
    if add_struct {
    
        // Instantiate config params struct in the configuration unit
        gened_code.add(append("extend ", <config_u'name> , "{")); 
        gened_code.add(append("params : ", <config_s'name>, ";")); 
        gened_code.add(append("};")); 
    };
    
    // instantiate the config unit + get_config() + configure()

    gened_code.add(append("extend ", <sub_type'exp>, " ", <component'name>, 
                          " {"));  
    gened_code.add(append("config : ", <config_u'name>, " is instance;")); 
    gened_code.add(append("get_config() :", <config_s'name>, " is {")); 
    gened_code.add(append("result = config.params.copy();" ) ); 
    gened_code.add(append("};")); 
    gened_code.add(append("configure(ctr : uint, new_params : ",
                          <config_s'name>, ") is empty;")); 
    gened_code.add(append("};")); 
    
    return(str_join(gened_code, ""));    
}; // define <uvm_config_structure'statement>


'>




<'

// Update config parameters struct fields:
//   copy current paramters struct
//   update requested fields
//   pass the config params struct, using configure() method
define <uvm_configure_fields'action> 
"uvm_configure <cfg'exp> <unit'exp> {<field'name>;...} {<field_value'exp>;...}" as computed {
    
    var gened_code: list of string;
   
    gened_code.add(append("var new_sub_params := ",  <unit'exp>, 
                          ".get_config();" ));

    for each (f) in <field'names> { 
#ifdef UVM_CONFIG_ALL_TYPES {
    gened_code.add(append("new_sub_params.", f, " = ",  <field_value'exps>[index], ";"));
} #else {
        gened_code.add(append("new_sub_params.assign_field(\"", 
                           f,                    
                              "\", ",
                              <field_value'exps>[index], ".unsafe());" 
                             ));
};
    };        

    gened_code.add(append(<unit'exp>, ".configure( ",  
                          <cfg'exp>, ", new_sub_params);"  ));
    return(str_join(gened_code, ""));    
}; // define <uvm_configure_fields'action>




'>

 <'

// Update config parameters struct fields:
//   copy current paramters struct
//   update requested fields
//   pass the config params struct, using configure() method
define <uvm_configure_fields2'action> 
"uvm_configure <cfg'exp> <unit'exp> <field'name> <field_value'name>" as computed {
    
    var gened_code: list of string;
   
    gened_code.add(append("var new_sub_params := ",  <unit'exp>, 
                          ".get_config();" ));
    
   
        
        
    gened_code.add(append("new_sub_params.assign_field1(\"", 
                          <field'name>, "\", \" ",
                          <field_value'name>, "\");" ));

    
    gened_code.add(append(<unit'exp>, ".configure( ",  
                          <cfg'exp>, ", new_sub_params);"  ));
   // out( gened_code);
    return(str_join(gened_code, ""));    
}; // define <uvm_configure_fields'action>

 '>




1) add macro + function of "assign a field that is a list
            uvm_configure 1 ma_ex_env div {1; 2;3; 4};

2) 
