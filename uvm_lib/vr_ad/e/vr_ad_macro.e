## UVC MSI mode checksum: 4277721073
ß~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_macro.e

Title       : Register related macros 

Created     : 2003

Description : Macros for easily declaring registers and using register
              sequences.

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2014 Cadence Design Systems, Inc.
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
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

<'
package vr_ad;

//----------------------------------------------------------------------
// show maps: 
// A. show all address maps - ascii mode
//    - sh[ow] map[ssys.cbus_env.xcore.status_reg.fld_a]
// B. show all address maps - gui mode
//    - sh[ow] map[s] -win
// C. show a specific address map - ascii mode
//    - sh[ow] map[s] <num>
//         show map 1
// D. show a specific address map - gui mode
//    - sh[ow] map[s] <num> -win
//         show map 1 -win
//---------------------------------------------------------------------
// A:
define <vr_ad_show_maps'command> "sh[ow] map[s]" as {
    var maps := each vr_ad_map starting from sys;
    for each (m) in maps {out(dec(index)," ",m)};
};  
// B:
define <vr_ad_show_maps_vt'command> "sh[ow] map[s] <opt>win" as {
   vr_ad_manager.visualize_maps();
};  
// C:
define <vr_ad_show_map_report'command> "sh[ow] map[s] <number'num>" as {
   var maps := each vr_ad_map starting from sys;
   if <number'num> < maps.size() {
      maps[<number'num>].report();
   } else {
      out("Map index must be one of: ");
      for each (m) in maps {out(dec(index),". ",m)};
   };
};
// D:
define <vr_ad_show_map_vt'command> "sh[ow] map[s] <number'num> <opt>win" as {
   var maps := each vr_ad_map starting from sys;
   if <number'num> < maps.size() {
      maps[<number'num>].visualize();
   } else {
      out("Map index must be in: [0..",maps.size()-1,"]:");
      for each (m) in maps {out(dec(index),". ",m)};
   };
};

// trace ad alloc:
// Turns on the trace messages about the sets operations
define <vr_ad_trace_aloc'command> "trace ad al[loc][ (on|off)]" as {
   vr_ad_manager.set_alloc_trace("<3>" != "off");
}; 

type vr_ad_rw_todo_t : [GET_DRIVER, GET_STATIC, DO_OP ];

//----------------------------------------------------------------------
// Read register and write register Macros:
// A: read_reg <REG-FIELD>
// B: read_reg {<OP-CONSTRAINTS>} <REG-FIELD>
// C: write_reg <REG-FIELD> {<REG-CONSTRAINTS>}
// D: write_reg {<OP-CONSTRAINTS>} <REG_FIELD> {<REG-CONSTRAINTS>}
// E: write_reg <REG_FIELD> val[ue] <VALUE>
// F: write_reg {<OP-CONSTRAINTS>} <REG-FIELD> val[ue] <VALUE>}
// G: write_reg <REG-FIELD> {<REG-ASSIGNMENTS>}
//----------------------------------------------------------------------
#ifndef STANDARD_E {



extend global {
    vr_ad_get_field(src : vr_ad_reg) : vr_ad_reg is {
        if src != NULL {
            result = src.copy();
        } else {
            result = new;
        };
            
    };
    // replace with above
    rw_reg_new_reg(los:list of string,reg_name:string,reg_field:string) is {
        los.add(appendf("global.vr_ad_manager.cur_reg = NULL;"));

        los.add(appendf("var %s:typeof(%s);",reg_name, reg_field));
	los.add(appendf("if %s == NULL {",reg_field));
	los.add(appendf(   "%s = new;",reg_name));
	los.add(        "} else {");
        los.add(appendf(    "%s = %s.copy();",reg_name,reg_field));
	los.add(appendf(   "if %s.in_model { global.vr_ad_manager.cur_reg = %s;};", reg_field, reg_field));
	los.add(        "};");
    };    
           
    _vr_ad_tmp_driver : vr_ad_sequence_driver;
    _vr_ad_tmp_static_reg : vr_ad_reg;
    
    vr_ad_get_driver_and_set_seq(a_seq : vr_ad_sequence, oper : REG vr_ad_operation, 
                                 reg : vr_ad_reg, to_do : vr_ad_rw_todo_t , 
                                 direction : vr_ad_rw_t, location : string) @sys.any is {
        if to_do == GET_DRIVER {
            // init global flags
            global.vr_ad_manager.bd = FALSE;
            _vr_ad_tmp_driver = NULL;

            if a_seq != NULL {_vr_ad_tmp_driver = a_seq.driver};
            if oper != NULL {oper.as_a(REG vr_ad_operation).reg = reg; _vr_ad_tmp_driver = oper.driver};
           
            if a_seq != NULL {
                a_seq.update_last_sequence(a_seq);
            };
            return;
        }; //  if to_do == GET_DRIVER
        
        if to_do == GET_STATIC {

            if _vr_ad_tmp_driver == NULL  { 
                if oper != NULL {
                    if oper.driver is a vr_ad_sequence_driver {
                        _vr_ad_tmp_driver = oper.driver;
                    } else {
                        if get_all_units(vr_ad_sequence_driver).size() == 1 {    
                            _vr_ad_tmp_driver = get_all_units(vr_ad_sequence_driver)[0];
                        };
                    };
                } else {
                    // no driver, no oper - try to assign/create them
                    if get_all_units(vr_ad_sequence_driver).size() == 1 {
                        _vr_ad_tmp_driver   = get_all_units(vr_ad_sequence_driver)[0];
                        oper = new  with {
                            .reg = reg;
                            .direction = direction;
                            .driver = _vr_ad_tmp_driver;
                        };
                    };
                };
            };
            if _vr_ad_tmp_driver == NULL and a_seq == NULL and oper == NULL  {
                // else - report of missing info 
                error("When calling read_reg/write_reg outside sequence scope, the '.driver' field of the operation must be constrained.");
            };
            
            if global.vr_ad_manager.cur_reg != NULL  {                
                _vr_ad_tmp_static_reg = global.vr_ad_manager.cur_reg;
                if _vr_ad_tmp_static_reg == NULL {
                    _vr_ad_tmp_static_reg = reg;
                };
                _vr_ad_tmp_static_reg.create_static_info_if_needed();
            } else {
                _vr_ad_tmp_static_reg =_vr_ad_tmp_driver.get_static_reg(reg.kind, oper, a_seq);
            };
            reg.packing_mode =  _vr_ad_tmp_static_reg.packing_mode;
            reg.copy_static_info( _vr_ad_tmp_static_reg);
            if a_seq != NULL {global.vr_ad_manager.bd = a_seq.backdoor};
 
            //if oper != NULL and oper.backdoor {  global.vr_ad_manager.bd = TRUE;};
            if oper != NULL {  global.vr_ad_manager.bd = oper.backdoor;};

            // Handling multiple-drivers race
            var d_idx := vr_ad_manager.rsds.first_index(it == _vr_ad_tmp_driver);
            vr_ad_manager.cur_regs[d_idx] = vr_ad_manager.cur_reg;
            vr_ad_manager.cur_reg_files[d_idx] = vr_ad_manager.cur_reg_file;
            vr_ad_manager.bds[d_idx] = vr_ad_manager.bd;

            
            return;
        }; // if to_do == GET_STATIC
        
        if to_do == DO_OP {
        
            /// execute
            if  _vr_ad_tmp_static_reg.is_indirect( _vr_ad_tmp_driver.addr_map) {
                //currently we don't handle indirect access outside sequence scope
                if a_seq == NULL {
                    error("Cannot read/write indirect register outside sequence scope.");
                };
                if oper == NULL {
                    a_seq.do_indirect_seq(reg, direction);
                    a_seq.indirect_seq.set_src_location(location);
                } else {
                    a_seq.do_detailed_indirect_seq(reg, direction, oper);
                };
                
                a_seq.indirect_seq.set_src_location(location);
            } else {
                // 
                if oper == NULL and a_seq != NULL {
                    a_seq.do_reg_op(reg, direction,  _vr_ad_tmp_static_reg, location);
                } else {
                    if a_seq != NULL {
                        a_seq.do_reg_op_copy(oper, _vr_ad_tmp_static_reg);
                    } else {
                        if oper == NULL {
                            oper = new  with {
                                .reg = reg;
                                .direction = direction;
                                .driver = _vr_ad_tmp_driver;
                            };
                        };
                        _vr_ad_tmp_driver.execute_item(oper);
                    };
                };
            };
            if a_seq != NULL {
                a_seq.update_last_sequence(NULL);
            };
        };  // if !before
    }; // if to_do == DO_OP 
    
    /// TODO:
    /// add the check during compilation of no driver when in any TCM
    rw_reg_gen_op(los:list of string,reg_name:string,op_block:string,
                  op_str:string,direction:string, location : string, val_val : string,
                  assign_acts : list of string ) is {
        //this is needed to enable use of read/write reg macros 
        //outside sequences scope.
        //the me_as_seq var will be used in other methods also
        los.add(        "var me_any:any_struct = me;");
        los.add(        "var me_as_seq:vr_ad_sequence = me_any.as_a(vr_ad_sequence);");
        los.add(appendf("global.vr_ad_get_driver_and_set_seq(me_as_seq, NULL, %s, GET_DRIVER, %s, \" %s \");",
                       reg_name, direction, location));
     
        
        if op_str != "NULL" {           
            // generate the operation first to get the static_item
            los.add(appendf("var %s : REG vr_ad_operation;",op_str));
            los.add(appendf("gen %s keeping {",op_str));
            los.add(appendf(   ".reg == %s;", reg_name));
            los.add(appendf(   ".direction == %s;",direction));
            los.add(           ".source_location == source_location();");
            los.add(appendf(   "for it %s;",op_block));
            los.add(        "};");
        };
        
        los.add(appendf("global.vr_ad_get_driver_and_set_seq(me_as_seq, %s, %s, GET_STATIC, %s, \" %s \");",
                        op_str, reg_name,  direction, location));

        if assign_acts is not empty {
            los.add(appendf("%s.write_reg_rawval( vr_ad_macro___vr_ad_tmp_static_reg.read_reg_rawval());",reg_name));
          
            //apply the assign lines (with the reg name as prefix)
            for each in assign_acts {
                los.add(appendf("%s%s;",reg_name,it));
            };   
        };
        if val_val != "" {
            los.add(appendf("%s.write_reg_raw(0,%s,~0);", reg_name, val_val));
        }; 
        los.add(appendf("global.vr_ad_get_driver_and_set_seq(me_as_seq, %s, %s, DO_OP, %s, \" %s \");", 
                       op_str, reg_name, direction, location));
    };
    
    

    
     vr_ad_is_not_bd_or_update_field(oper : vr_ad_operation, seq : vr_ad_sequence) : bool is {
        result = FALSE;
        var t_driver : vr_ad_sequence_driver;
        if seq != NULL {
            t_driver = seq.driver;
        };
        if oper != NULL {
            t_driver = oper.driver;
        };
        var d_idx : uint;
        if t_driver != NULL {
            d_idx = vr_ad_manager.rsds.first_index(it == t_driver);
        } else {
            d_idx = 0;
        };
        if not vr_ad_manager.bds[d_idx]  {
            return TRUE;
        };
        if vr_ad_manager.update_fields[d_idx]  {
            return TRUE;
        };
    };
    
    
}; // global
    

define <vr_ad_read_reg'action> "[vr_ad_]read_reg[ <gen_op'block>] <reg_field'exp>" as computed {
    
    var los:list of string;
    var op_str:string = <gen_op'block>==""?"NULL":"reg_op";
    var me_str:string = <gen_op'block>==""?"me_as_seq":"NULL";
    var tmp_reg:string = "reg<?>";
    
    
    rw_reg_new_reg(los,tmp_reg,<reg_field'exp>);
    var user_code:string = dec("at line ",get_current_line_num(), " in @", get_current_module().sn_get_module().name);

    
    rw_reg_gen_op(los,tmp_reg,str_expand_dots(<gen_op'block>),
                  op_str,"READ", user_code, "", {});

    
    
    los.add(appendf("if (%s == NULL or !%s.in_model) and (global.vr_ad_is_not_bd_or_update_field(%s, %s) ) {%s = %s;};",<reg_field'exp>,<reg_field'exp>,op_str, me_str, <reg_field'exp>,tmp_reg));
//    los.add(appendf("if (%s == NULL or !%s.in_model) and (not global.vr_ad_manager.bd or global.vr_ad_manager.update_field) {%s = %s;};",<reg_field'exp>,<reg_field'exp>,<reg_field'exp>,tmp_reg));
    
    result = str_join(los,"");
};

define <vr_ad_write_reg'action> "[vr_ad_]write_reg[ <gen_op'block>] <reg_field'exp>[[[ keeping] {<gen_reg'exp>;...}]| val[ue] <val'exp>]" as computed {
    var los:list of string;
    var op_str:string = <gen_op'block>==""?"NULL":"reg_op";
    var me_str:string = <gen_op'block>==""?"me_as_seq":"NULL";
    var is_val:bool = <val'exp>!="";
    var tmp_reg:string = "reg<?>";
    
        
   rw_reg_new_reg(los,tmp_reg,<reg_field'exp>);    
    
    if !is_val {
        var keeping_block:string;
        if <gen_reg'exps> is not empty {
            keeping_block = appendf("%s",str_expand_dots(str_join(<gen_reg'exps>,";")));
        };
      
        // we generate the field, in case users put constraints on it
        
        los.add(appendf("if %s == NULL or !%s.in_model {",<reg_field'exp>,<reg_field'exp>));
        los.add(appendf(   "gen %s keeping {soft .kind == %s.kind;%s};",<reg_field'exp>,tmp_reg,keeping_block));
        los.add(appendf(   "%s = %s;",tmp_reg,<reg_field'exp>));
        los.add(        "} else {");
        los.add(appendf(   "gen %s keeping {%s};",tmp_reg,keeping_block));
        los.add(        "};");
    };
  
    var user_code:string = dec("at line ",get_current_line_num(), " in @", get_current_module().sn_get_module().name);

    //    los.add(appendf("if global.vr_ad_manager.cur_reg != NULL { %s = %s.copy()};",tmp_reg, <reg_field'exp>));
    rw_reg_gen_op(los, tmp_reg,
                  str_expand_dots(<gen_op'block>),
                  op_str,"WRITE", user_code, <val'exp>, {});
    
    // if a field or variable - copy to it the value from the op
    los.add(appendf("if (%s == NULL or !%s.in_model) and (global.vr_ad_is_not_bd_or_update_field(%s, %s)) {%s = %s;};",<reg_field'exp>,<reg_field'exp>,op_str, me_str  ,  <reg_field'exp>,tmp_reg));

//    los.add(appendf("if (%s == NULL or !%s.in_model) and (not global.vr_ad_manager.bd or global.vr_ad_manager.update_field) {%s = %s;};",<reg_field'exp>,<reg_field'exp>,<reg_field'exp>,tmp_reg));
 
        

    result = str_join(los,"");
};

   //----------------------------------------
   // G: Read modify Write
   // - write_reg <REG-FIELD> {<REG-FIELD-ASSIGNMENTS>}
   //      write_reg_fields tx_data {.data = 8000};
   //----------------------------------------
define <vr_ad_modify_reg_field1'action> "[vr_ad_]write_reg_fields[ <gen_op'block>] <reg_field'exp>[ {<assign'action>;...}]" as computed {
      {
          var los:list of string;
          var op_str:string = <gen_op'block>==""?"NULL":"reg_op";
          var me_str:string = <gen_op'block>==""?"me_as_seq":"NULL";
          var tmp_reg:string = "reg<?>";
          
          ///los.add(appendf("var %s:typeof(%s);",tmp_reg,<reg_field'exp>)); 
          ///los.add(appendf("%s = new;",tmp_reg));
          rw_reg_new_reg(los,tmp_reg,<reg_field'exp>);    
          
          rw_reg_gen_op(los,tmp_reg,str_expand_dots(<gen_op'block>),op_str,"WRITE", source_location(), "",  <assign'actions>); 
    
          los.add(appendf("if %s == NULL or !%s.in_model {%s = %s;};",<reg_field'exp>,<reg_field'exp>,<reg_field'exp>,tmp_reg));
          result = str_join(los,"");
      };
   };
} #else {
    define <vr_ad_read_reg'action> "[vr_ad_]read_reg[ <gen_op'block>] <reg_field'exp>" as {
        {};
    };
    define <vr_ad_write_reg'action> "[vr_ad_]write_reg[ <gen_op'block>] <reg_field'exp>[[[ keeping] <gen_reg'block>]| val[ue] <val'exp>]" as {
        {}; 
    };
    define <vr_ad_modify_reg_field1'action> "[vr_ad_]write_reg_fields[ <gen_op'block>] <reg_field'exp>[ {<assign'action>;...}]" as {
        {};
    };
};

//----------------------------------------------------------------------
// Define reg macro:
// A. Define a reg type + instantiate it in a register-file:
//               <NAME>     <REG_FILE> <OFFSET>
//    reg_def EX_TX_DATA XCORE      0x10    { 
//         <NAME>   <TYPE>            <MASK> <RESET VALUE>
//        +%status  : bool           : R   : 0x0;
//         %data    : uint(bits:31)  : RW  : 0x0;
//    };
// B. Define only a register type:
//               <NAME> 
//    reg_def EX_RX_DATA    { 
//         <NAME>   <TYPE>            <MASK> <RESET VALUE>
//        +%status  : bool           : R   : 0x0;
//         %data    : uint(bits:31)  : RW  : 0x0;
//    };
//----------------------------------------------------------------------
define <vr_ad_reg_def_imp'statement> "[vr_ad_]reg_def <reg_name'name>[ <agent_name'name> <addr'exp>] <b'block>" as computed {
   return vr_ad_reg_def_macro_2_e(<2>,<4>,<5>,str_expand_dots(<6>));
};

//----------------------------------------------------------------------
// Add a register list into a register file.
// The purpose in this macro is to save performance (doing new vs gen)
// - reg_list <LIST-NAME>[<LIST-SIZE>] of <REG-TYPE> at <OFSSET>[ step <STEP>]
//
//     extend EX_FILE vr_ad_reg_file {
//        reg_list regs[1000] of TX_MODE at 0x1000
//     };
//----------------------------------------------------------------------
define <vr_ad_reg_list'struct_member>  "reg_list <reg'name>\[<size'num>\] of <reg_type'name> at <addr'num>[ step <step'exp>]" as {
   !<reg'name>[<size'num>] : list of <reg_type'name> vr_ad_reg;
   add_registers() is also {
      var addr<?> : vr_ad_addr_t = <addr'num>;
      var step_addr<?> : vr_ad_addr_t = <step'exp|0>;
      for each in <reg'name> {
         if it == NULL {
            <reg'name>[index] = new;
         };
          add_with_offset(addr<?>, <reg'name>[index]);
         if step_addr<?> == 0 {
            // Succesive offsets
            addr<?> += <reg'name>[index].get_size();
         } else {
            // Step
            addr<?> += step_addr<?>;
         };
      };
   };
};


//----------------------------------------------------------------------
// Create SystemC-Ports for a given reg file
// 
// parameters are the system-C module name and the e reg file name
// in each line a port is a defined for a register (with a given type and hdl_path)
// or a nested reg file is declared.
// 
// the output of the macro is the unit holding the ports, and the 'connect'
// method which sets properly the port_ref field of the register
//----------------------------------------------------------------------

define <vr_ad_sc_ports'statement> "vr_ad_port_unit [<module_name'name> ]for <ref_file_kind'name> vr_ad_reg_file (<SC_KIND>simple_port[s]|sc_signal[s]|tlm_reg_api) <b'block>" as computed {

    if <SC_KIND> == "tlm_reg_api" {
        result = vr_ad_tlm_reg_api_for_reg_file(<module_name'name>,<ref_file_kind'name>,
                                                str_expand_dots(<b'block> ), "tlm_reg");   
    };

    if <SC_KIND> == "simple_ports" or <SC_KIND> == "simple_port" {
        result = vr_ad_sc_ports_for_reg_file(TRUE,<module_name'name>,<ref_file_kind'name>,  
                                             str_expand_dots(<b'block> ));   
    };
    
    if <SC_KIND> == "sc_signals" or <SC_KIND> == "sc_signal" {
        result = vr_ad_sc_ports_for_reg_file(FALSE,<module_name'name>,<ref_file_kind'name>, 
                                             str_expand_dots(<b'block> ));   
    };


    if result == "ERR1" {
        error("Wrong vr_ad ports statement. Each line must begin with 'reg_port' or 'reg_file_port' or 'tlm_reg' ");
    };
    
    if result == "ERR2" {
        error("Wrong vr_ad ports statement. 'reg_port' lines should have exactly two parameters");
    };
    
    if result == "ERR3" {
        error("Wrong vr_ad ports statement. Bad 'reg_port_file' line");
    };
};

define <vr_ad_ud_sc_ports'statement>
"vr_ad_port_unit [<module_name'name> ]for <ref_file_kind'name> vr_ad_reg_file user_defined[ ]=[ ]<ud_name'name> <b'block>" as computed {

    result = vr_ad_tlm_reg_api_for_reg_file(<module_name'name>,<ref_file_kind'name>,
                                            str_expand_dots(<b'block> ), <ud_name'name>);   
    
    if result == "ERR1" {
        error("Wrong vr_ad ports statement. Each line must begin with 'reg_port' or 'reg_file_port' or 'tlm_reg' ");
    };
    
    if result == "ERR2" {
        error("Wrong vr_ad ports statement. 'reg_port' lines should have exactly two parameters");
    };
    
    if result == "ERR3" {
        error("Wrong vr_ad ports statement. Bad 'reg_port_file' line");
    };
};

define <vr_ad_ud_sc_model'statement>
"vr_ad_add_sc_model <model_name'name> <b'block>" as computed {
    result = vr_ad_add_sc_model(<model_name'name> , str_expand_dots(<b'block> ));
  
    if result == "ERR1" {
        error("You should supply the signatures of the read_method_header and write_method_header of ", 
              <model_name'name> );
    };
};

 #ifndef STANDARD_E {
    define <vr_ad_debug_def_reg'statement> "VR_AD_DEBUG_DEF_REG" as computed {
       result = "{;}";
       vr_ad_manager.create_file_from_def_reg = TRUE;
    };
    
    define <vr_ad_debug_def_reg'action> "VR_AD_DEBUG_DEF_REG" as {
       vr_ad_manager.create_file_from_def_reg = TRUE;
    };
    
    define <vr_ad_create_reg_cov'command> "write reg cov def <file_name'string>" as {
       files.write_string_list("<file_name'string>",vr_ad_manager.get_reg_filed_cover());
    };  
 };
'>



