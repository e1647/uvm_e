## UVC MSI mode checksum: 4057731451
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_imp.e

Title       : Register model - implementation 

Created     : 2003

Description : This file contains the implementation of the register model

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2015 Cadence Design Systems, Inc.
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
import vr_ad_api;
import vr_ad_sets;

extend global {

    vr_ad_sc_ports_for_reg_file(sc_vars : bool, module_name:string,reg_file_kind:string,
                                eblock:string):string is {
        
        var blk := str_replace(eblock,"{","");
        blk = str_replace(blk,"}","");                          
        var actions:list of string = str_split(blk,";");
        
        for each in actions {
            if it !~ "/reg_port/" and it !~ "/reg_file_port/" {
                return "ERR1";
            };
        };
        
        var los:list of string;
        var connect_los:list of string;
        
        //the ports unit
        los.add(appendf("unit vr_ad_%s_ports_u {",reg_file_kind));
        if module_name != "" {
            los.add(appendf("keep me.hdl_path() == %s;",quote(module_name)));
        };
        los.add(appendf("api_to_sc : vr_ad_ud_reg_memory_api_u is instance;"));

        for each (l) in actions {
            if l ~ "/reg_port/" {
                //assumes format: reg_port <reg_name> path is <hdl_path>
                var body:string = str_replace(l,"reg_port","");
                var params:list of string = str_split(body,"path is ");
                          
                if params.size() != 2 {return "ERR2"};
                
                //replace name in case of list items
                var orig_reg_name:string = str_replace(params[0]," ","");
                var reg_name := str_replace(orig_reg_name,"[","_");
                reg_name = str_replace(reg_name,"]","");
                
                var port_type := "vr_ad_data_t";
                var port_path := str_replace(params[1]," ","");
                
                los.add(appendf("reg_port_%s: inout simple_port of %s is instance;",reg_name,port_type));
                los.add(appendf("keep reg_port_%s.hdl_path() == %s;",reg_name,quote(port_path)));
                los.add(appendf("keep bind(reg_port_%s,external);",reg_name));
                if sc_vars {
                   los.add(appendf("keep reg_port_%s.sc_variable() == TRUE;",reg_name));
                };
                
                connect_los.add(appendf("reg_file.%s.port_ref = reg_port_%s;",orig_reg_name,reg_name));
                //call again set_backdoor_auto_update() to update with the port reference
                connect_los.add(appendf("if reg_file.%s.get_backdoor_auto_update() {",orig_reg_name));
                connect_los.add(appendf(   "reg_file.%s.set_backdoor_auto_update(TRUE);",orig_reg_name));
                connect_los.add(appendf("};"));
            } else {
                //assumes format: reg_file_port <name>:<kind> vr_ad_reg_file 
                var body:string = str_replace(l,"reg_file_port","");
                body = str_replace(body,"vr_ad_reg_file","");
                var params:list of string = str_split(body,":");
                if params.size() != 2 {return "ERR3"};
                
                var rf_name := str_replace(params[0]," ","");
                var rf_kind := str_replace(params[1]," ","");
                
                los.add(appendf("vr_ad_%s_ports : vr_ad_%s_ports_u is instance;",rf_kind,rf_kind));
                
                connect_los.add(appendf("vr_ad_%s_ports.connect(reg_file.%s);",rf_kind,rf_name));
            };
        };
        
        los.add(appendf(        "connect(reg_file:%s vr_ad_reg_file) is {",reg_file_kind));
        los.add(                   connect_los);
        los.add(                "};");--end of connect method
        
        los.add(             "};");--end of unit definition
        
        result = str_join(los,"");           
    };

                          
    vr_ad_tlm_reg_api_for_reg_file(module_name:string, reg_file_kind:string,
                                   eblock:string, sc_model: string):string is {
        
        var blk := str_replace(eblock,"{","");
        blk = str_replace(blk,"}","");
        
        var los         : list of string;                  
        var connect_los : list of string;                  
        var regs_fields : list of string;
        var fields_code : list of string;
        // assumes format: tlm_reg|reg_port <reg_name> path is <hdl_path>
        var actions     : list of string = str_split(blk,"reg_port");
               
        if actions is empty {
            actions = str_split_all(blk,"tlm_reg");
        };
        
        // the tlm api unit
        los.add(appendf(     "unit vr_ad_%s_ports_u {",reg_file_kind));
        if module_name != "" {
            los.add(appendf(    "keep me.hdl_path() == %s;",quote(module_name)));
        };
        los.add(appendf("api_to_sc : vr_ad_ud_reg_memory_api_u is instance;"));
        if sc_model == "tlm_reg" {
            los.add(appendf(    "keep soft agent_code() == {\"#include \\\"%s_tlm_regs_api.h\\\";\"};",
                                reg_file_kind));
        };
        
        var api_type : string = sc_model == "tlm_reg" ? "tlm_reg_api" : "ud_api";
        
        for each (l) in actions {
            if l == "" {continue};
            var params:list of string = str_split(l,"path is");

            // replace name in case of list items
            var orig_reg_name:string = str_replace(params[0]," ","");
            var reg_name := str_replace(orig_reg_name,"[","_");
            reg_name = str_replace(reg_name,"]","");
            var port_path : string; 
            var fields_path : string;
            
                        
            if params[1] ~"...with reg_sc_flds..." {
                port_path = str_replace($1," ","");  
                fields_path = $2;
            } else {
                port_path = str_replace(params[1]," ","");
            };
                        
            port_path = str_replace(port_path, ";", "");
           

            los.add(appendf("%s_%s:   vr_ad_%s_u is instance;", api_type, reg_name, 
                            //str_upper(api_type),
                            api_type));
            los.add(appendf("keep %s_%s.hdl_path() == %s;",api_type,reg_name,quote(port_path)));
            
            if api_type == "ud_api" {
                connect_los.add(appendf("reg_file.%s.%s = %s_%s;",orig_reg_name,api_type,api_type, reg_name));
                connect_los.add(appendf("%s_%s.reg = reg_file.%s;",api_type, reg_name,orig_reg_name));
                connect_los.add(appendf("%s_%s.p_reg_file = reg_file;",api_type,orig_reg_name));
                connect_los.add(appendf("%s_%s.p_vr_ad_ud_reg_memory_api_u = me.api_to_sc;",api_type,orig_reg_name));
            };
            
            if fields_path != "" {
                fields_path = str_replace(fields_path, " ", "");
                regs_fields = str_split(fields_path,";");
                for each (f) in regs_fields {
                    if f != "" {
                        los.add(appendf("write_%s_%s_p : out method_port of vr_ad_sc_reg_write_field_%s is instance;",
                                        orig_reg_name, f , sc_model));
                        los.add(appendf("keep bind (write_%s_%s_p, external);",
                                        orig_reg_name, f));
                        los.add(appendf("keep soft write_%s_%s_p.hdl_path() == append(%s,\".\", \"%s\", \".\", %s_%s.get_write_field_path());",
                                        orig_reg_name, f,  quote(port_path), f, api_type,orig_reg_name ));
                        
                        los.add(appendf("read_%s_%s_p : out method_port of vr_ad_sc_reg_read_field_%s is instance;",
                                        orig_reg_name, f , sc_model));
                        los.add(appendf("keep bind (read_%s_%s_p, external);",
                                        orig_reg_name, f));
                        los.add(appendf("keep soft read_%s_%s_p.hdl_path() == append(%s, \".\",\"%s\", \".\", %s_%s.get_read_field_path());",
                                        orig_reg_name, f,  quote(port_path), f, api_type,orig_reg_name ));
                        fields_code.add(append("read_field(f_name : string) : vr_ad_data_t is also {",
                                               "if f_name ~ \"", f, "\" then {  ",
                                               "result = p_reg_file.as_a(", reg_file_kind, " vr_ad_reg_file).", 
                                               sc_model,"_ports_unit.read_",orig_reg_name, "_", f,"_p$();};};"));
                        fields_code.add(append("write_field(f_name : string, data :  vr_ad_data_t ) is also {",
                                               "if f_name ~ \"", f, "\" then {   ",
                                               "p_reg_file.as_a(", reg_file_kind, " vr_ad_reg_file).", 
                                               sc_model,"_ports_unit.write_",orig_reg_name, "_", f,"_p$(data);};};"));
                    };
                };
            };
        }; // for each (l) in actions 
        
        if fields_code is not empty {
            connect_los.add(appendf("reg_file.%s_ports_unit = me;", sc_model));
        };
        los.add(appendf(        "connect(reg_file:%s vr_ad_reg_file) is {",reg_file_kind));
        los.add(                   connect_los);
        los.add(                "};");--end of connect method
        
        los.add(             "};");--end of unit definition
        
        if fields_code is not empty {
            los.add(appendf("extend %s vr_ad_reg_file {", reg_file_kind ));
            los.add(appendf("!%s_ports_unit : vr_ad_%s_ports_u; };",   sc_model, reg_file_kind));
            los.add(append("extend ",   str_upper(sc_model)," vr_ad_ud_api_u { "));
            los.add(fields_code);
            los.add("};");
        };
        result = str_join(los,"");      
        
    };
                          
    vr_ad_add_sc_model(model_name:string,   eblock:string) :string is {
      
        if eblock  ~ "{...}" {eblock = $1};
        var actions   : list of string = str_split(eblock,";");     
        var los       : list of string;
        var reg_api   : bool;
        var rw        : string;  
        var m_n       : string;
        var remain    : string;
        var unit_code : list of string;
        
        los.add(append("extend vr_ad_sc_reg_api_kind : [", str_upper(model_name), "];"));
        unit_code.add(append("extend ", str_upper(model_name), " vr_ad_ud_api_u {"));
        
        if actions.size() < 2 {return "ERR1"};
        for each (l) in actions {
            m_n = "";remain=""; reg_api = TRUE;
           
            if l ~ "sc_read_api ..." {
                rw = "read";
                remain = $1;
            };
            if l ~ "sc_write_api ..." {
                rw = "write";
                remain = $1;
            };
            if l ~ "sc_read_field_api ..." {
                reg_api = FALSE;
                rw = "read";
                remain = $1;
            };
            if l ~ "sc_write_field_api ..." {
                reg_api = FALSE;
                rw = "write";
                remain = $1;
            };
                          
           
            if remain ~ "*..." {
                m_n = $1;    
                remain = $2;
            };
           
                         
            if reg_api {
                // define the method header type
                los.add(append("method_type vr_ad_sc_reg_", rw, "_", model_name,    
                               " ", remain, ";"));
                // api to read/write register
                unit_code.add(append (rw, "_p : out method_port of vr_ad_sc_reg_", rw, "_",
                                      model_name, " is instance;") );
                
                unit_code.add(append ("keep bind(", rw, "_p, external);"));
                unit_code.add(append ("keep ", rw,"_p.hdl_path() == \"",  m_n, "\";"));
                if rw == "read" {
                    unit_code.add(append ("read() : vr_ad_data_t is {"));
                    unit_code.add(append ("result = ", rw, "_p$();"));
                } else {
                    unit_code.add(append ("write(data :  vr_ad_data_t ) is {"));
                    unit_code.add(append ("write_p$(data);"));
                };
                unit_code.add(append ("};"));
            } else {
                // api to read/write field
                // define the method header type
                los.add(append("method_type vr_ad_sc_reg_", rw, "_field_", model_name,    
                               " ", remain, ";"));                
                unit_code.add(append ("get_", rw, "_field_path() : string is { result =  \"",  m_n, "\";};"));
            };
        }; // for each  (l) in actions              
        unit_code.add(append ("};")); // close of extend ", str_upper(model_name), " vr_ad_ud_api_u {

        los.add(unit_code);
        result = str_join(los,"");                 
    };
    
    vr_ad_reg_def_macro_2_e(reg_name : string, reg_file_name : string,
                            offset : string, eblock : string) : string is {
        var los : list of string;
        los.add(append("{extend vr_ad_reg_kind :  [",reg_name,"];"));
        los.add(append("extend ",reg_name," vr_ad_reg {"));
        
        var fields : list of string;
        var blk : string;
        var reg_fields     : list of string;
        var reg_types      : list of string;
        blk = str_expand_dots(eblock);
        if blk ~ "/^\s*{(.*)}\s*$/" {
            blk = append($1,";");
        };
        // Must split according to "{" and "}" because user can use
        // "when XXX reg { reg_def ..."
        blk = str_replace(blk,";",";^^^^");
        blk = str_replace(blk,"{","{^^^^");
        blk = str_replace(blk,"}","^^^^}");
        fields = str_split(blk,"^^^^");
        var reg_field : string = str_lower(reg_name);   
        var fields_names : list of string;
        var fields_attributes : list of string;
        var fields_access : list of string;
          
        for each (f) in fields {
            if f ~ "/^\s*reg_fld\s*([!%]*)([][a-zA-Z0-9_]*)\s*:\s*([][a-zA-Z][^;]*)/" {
                var f_cover    : bool;
                var f_cover_t  : string;
                var f_name     : string = $2;
                var f_type     : string;
                var remain_fld : string = $3;
                var remain : list of string = str_split(remain_fld, ":");
                var f_no_gen : string = ($1 ~ "/!/" ? "!" : "");
                reg_fields.add(f_name);
                // Have the following cases:
                // 1. field : byte | uint | bit | bool ...
                // 2. field : uint(bits:<num>)
                // 3. field : byte | uint | bit | bool : <MASK> : <RESET_VAL>
                // 4. field : uint(bits:<num>)         : <MASK> : <RESET_VAL> 
                // Since I splited by ":", I want to return "bits" + ":" + <num> 
                // to one word
                if remain[0] ~ "/\(/" {
                    remain[1] = append(remain[0],":",remain[1]);
                    compute remain.pop0();
                };
                f_type = remain.pop0();
                reg_types.add(f_type);
                for each (attr) in remain {
                    remain[index] = str_replace(attr,"/\s/","");
                };
                // I check that the "cov" is in the right place:
                // 1. field : type : cov|cov_r|cov_w|cov_rw
                // 2. field : type : mask : reset [: future extensions] : cov
                // One corner case can be:
                // 3. field : type : mask : cov (cov is an enum of reset value)
                // conclusion: "cov" can not be located in 3rd place
                if remain.last(TRUE) ~ "/^cov/" and remain.size() != 2 {
                    f_cover =  TRUE;
                    f_cover_t = remain.pop();
                };
                los.add(append("    %",f_no_gen, f_name," : ",f_type,"; "));
                // Remove list size from the field name:
                // fname[4] : list of byte
                // Note that I do that only AFTER the f_name is written for a field
                f_name = str_replace(f_name,"/\[.*\]/","");
                if remain is not empty {
                    #ifdef VR_AD_ON_DEMAND_STATIC_INFO { 
                        if remain.size() == 2 {
                            //reg_reset_values.add(remain[1]);
                            var reset_val:string = remain[1];
                            var full_name:string = append(reg_name,f_name);
                            if !vr_ad_manager.all_reg_field_names.key_exists(full_name) {
                                vr_ad_manager.all_reg_field_names.add(full_name);
                                vr_ad_manager.all_reg_field_reset_vals.add(reset_val);
                            };
                        };
                    };--#ifdef  
                    
                    fields_names.add(f_name);
                    fields_attributes.add(append(",{",str_join(remain.apply(quote(it)),";"),"});" ) );
                    fields_access.add(remain[0]);
                };
                if f_cover {
                    los.add(vr_ad_reg_fld_cov(reg_name,reg_field,f_name,f_type, f_cover_t));
                };
            } else {
                los.add(f);
            };
        };
       
        // attributes of all fields
        
        assert fields_names.size() == fields_attributes.size();
        
        los.add(append(reg_name,
                       "_update_attributes(update_field : bool , name : string)",
                       ": vr_ad_field_attribute_t is  { if update_field {"));
        
        for each in fields_names {
            
            los.add(append("        update_field_attributes(",
                           quote(it), fields_attributes[index]));
        };
        los.add(append("     } else {     ")); 
        for each in fields_names {
            los.add(append("        if name == \"", it, "\" {result = ", fields_access[index], "}; "));
        };
        los.add("    }; };};");
                
     
        

        
        if reg_file_name != "" {
            los.add(append("extend ",reg_file_name," vr_ad_reg_file {"));
            los.add(append("    %",reg_field," : ",reg_name," vr_ad_reg;"));
            los.add("    add_registers() is also {");
            los.add(append("        add_with_offset(",offset,",",reg_field,");"));
            los.add("    };");
            los.add("};");
        }; // if <3> != "" 
        los.add("}");
        #ifndef STANDARD_E {
            if vr_ad_manager.create_file_from_def_reg {
                var f : file;
                f =  files.open("temp.e","a","text file");
                files.write(f,"<'");
                for each (l) in los {
                    files.write(f,l);
                };
                files.write(f,"'>"); --<'
                files.close(f);
            };
            };
                              return str_join(los," ");
                              };
    
                              // Adds field coverage
                              // Supprt for cov, cov_r, cov_w, cov_rw
   vr_ad_reg_fld_cov(reg_name : string, reg_field : string, f_name : string, f_type : string, cover_t : string) : list of string is {
#ifndef VR_AD_NO_COVER {    
#ifndef VR_AD_NO_AUTO_COVER {    
       case cover_t {
           "cov" : {
               result.add(append("    cover reg_access(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe();"));
               result.add("    };");
           };
           "cov_rw" : {
               result.add(append("    cover reg_access(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction;"));
               result.add("    };");
           };
           "cov_r" : {
               result.add(append("    cover reg_access(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == WRITE, text=\"READ only\";"));
               result.add("    };");
           };
           "cov_w" : {
               result.add(append("    cover reg_access(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == READ, text=\"WRITE only\";"));
               result.add("    };");
           };
           default : {
               error("Unknown cover type: ", cover_t, ", defined for field '", f_name, "' of register kind '", reg_name,"'.");
           };
       };
                              
       case cover_t {
           "cov" : {
               result.add(append("    cover reg_updated_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe();"));
               result.add("    };");
           };
           "cov_rw" : {
               result.add(append("    cover reg_updated_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction;"));
               result.add("    };");
           };
           "cov_r" : {
               result.add(append("    cover reg_updated_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == WRITE, text=\"READ only\";"));
               result.add("    };");
           };
           "cov_w" : {
               result.add(append("    cover reg_updated_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == READ, text=\"WRITE only\";"));
               result.add("    };");
           };
           default : {
               error("Unknown cover type: ", cover_t, ", defined for field '", f_name, "' of register kind '", reg_name,"'.");
           };
       };                              
};
};
#ifdef VR_AD_USER_TIMED_COVER {    
       case cover_t {
           "cov" : {
               result.add(append("    cover user_defined_reg_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe();"));
               result.add("    };");
           };
           "cov_rw" : {
               result.add(append("    cover user_defined_reg_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction;"));
               result.add("    };");
           };
           "cov_r" : {
               result.add(append("    cover user_defined_reg_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == WRITE;"));
               result.add("    };");
           };
           "cov_w" : {
               result.add(append("    cover user_defined_reg_cover(kind == ",reg_name,") is also {"));
               result.add(append("        item ",reg_field,"_",f_name," : ",
                                 f_type," = ",f_name,".unsafe() using no_collect;"));
               result.add(append("        cross ",reg_field,"_",f_name,", direction using ignore = direction == READ;"));
               result.add("    };");
           };
           default : {
               error("Unknown cover type: ", cover_t, ", defined for field '", f_name, "' of register kind '", reg_name,"'.");
           };
       };
                              
};                              
                              
   }; 
    
                          

};               
                          
#ifdef STANDARD_E {
   extend vr_ad_base {
      reset() is only {};
   };
   extend vr_ad_group {
      add_with_offset(offset : vr_ad_addr_t,ad_item : vr_ad_base ) is only {};
   };
};

#ifndef STANDARD_E {



    
extend vr_ad_manager {
   private !trace_alloc : bool;
   private !sys_logger_need_update : bool;
   // When create_file_from_def_reg is TRUE, the "def_reg" macro will create
   // temp.e file with all register definitions extracted from the macro files
   !create_file_from_def_reg : bool; 
   // holds tha last sequence, used for "gen op" to update parent_sequence
   private !last_sequence : any_sequence;
   
   // Temporary field that holds all coverage definitions to print into file.
   // Temp solution for eAnalyzer DACM issue
   private coverage_reg_defs : list of string;
   
   private num2hex : list of string;
    
   !bd : bool;

        
                          
   add_reg_field_cover(s : string) is {
      coverage_reg_defs.add(s);
   };
   
   get_reg_filed_cover() : list of string is {
      result.add("This file was automatically created by the command 'write reg cov def'");
      result.add("<'");
      result.add(coverage_reg_defs);
      result.add("'>"); -- <'
   };
   
   set_last_sequence(s : any_sequence) is {
      last_sequence = s;
   };
   get_last_sequence() : any_sequence is {
      result = last_sequence;
   };
   
   set_alloc_trace(on_off : bool) is {
      trace_alloc = on_off;
      out("Address allocation tracing is now ", (on_off ? "on" : "off"));
   };
   
   get_alloc_trace() : bool is {result = trace_alloc};
   
   set_sys_logger_need_update(val : bool) is {
      sys_logger_need_update = val;
   };
   
   get_sys_logger_need_update() : bool is { 
      result = sys_logger_need_update;
   };
   
   // Returns whether allocation message should be printed
   alloc_trace() : bool is {
      if not trace_alloc {return FALSE};
      // if trace_alloc flag is turned on - make sure sys.logger will catch it.
      // if user issued "test" again, sys.logger no longer contains the tag
      // therefor I hold another flag "sys_logger_need_update" and update
      // the logger when needed.
      if sys_logger_need_update {
         specman("set message -logger=sys.logger -add -tags={VR_AD_ALLOC}");
         sys_logger_need_update = FALSE;
      };
      result = TRUE;
   };
   
   get_size_of_field(s : any_struct, f : rf_field, depth : uint) : int is {
      var ft : rf_type = f.get_type();
      case {
         
         // Field is boolean
         ft is a rf_bool  { 
            result += 1;
         };
         
         // Field is scalar
         ft is a rf_scalar (rfs)  { 
            result += rfs.get_size_in_bits();;
         };
         
         // Field is struct
         ft is a rf_struct  {
            var s_fld : any_struct = f.get_value(s).get_value().unsafe();
            result += get_size_in_bits_internal(s_fld,depth+1);
         };
         
         // Field is string
         ft is a rf_string  { 
            var s_fld : string = f.get_value(s).get_value().unsafe();
            result += str_len(s_fld)*8; 
         };
         
         // Field is list
         ft is a rf_list (rfl)   { 
            // get the value holder of the list
            var vh := f.get_value(s);
            // gte the type of the list
            var l_type : rf_type = rfl.get_element_type();
            var list_len : int;
            list_len = rf_manager.get_list_size(vh);
            
            case {
               // Field is boolean
               l_type is a rf_bool  { 
                  result += list_len * 1;
               };
               
               // List element are scalars
               l_type is a rf_scalar (rfs) {
                  result += list_len * rfs.get_size_in_bits();;
               };
               
               // List elements are structs
               l_type is a rf_struct {
                  for i from 0 to list_len - 1 {
                     var s_fld : any_struct = 
                     rf_manager.get_list_element(vh,i).get_value().unsafe();
                     result += get_size_in_bits_internal(s_fld,depth+1); 
                  };
               };
               // List elements are strings
               l_type is a rf_string {
                  for i from 0 to list_len - 1 {
                     var s_fld : string = 
                     rf_manager.get_list_element(vh,i).get_value().unsafe();
                     result += str_len(s_fld)*8; 
                  };
               };
               
               // Default, I don't know what is it
               default {
                  error("type of ",me, ".",f.get_name()," is not supported");
               };
               
            };
         };
         
         // Default,  I don't know what is it
         default {
            error("type of ",me, ".",f.get_name()," is not supported");
         };
      };
      
   };
   
   // In order to prevent endless recursion, I check for the depth
   // I know that the chances are very low but you can never know...
   get_size_in_bits_internal(s : any_struct, depth : uint) : uint is {
      assert s != NULL
      else error("Cannot calculate size of a NULL struct.\n",
      "Register must not contain a NULL struct as a physical field");
      var rf_st : rf_struct = rf_manager.get_exact_subtype_of_instance(s);
      // Check for endless loop, 1000 seem to me large enough.
      assert depth < 1000
        else error("Endless loop.\n",
         "Backpointers cannot be physical fields in ",s );
      for each (f) in rf_st.get_fields() {
         if f.is_visible() and f.is_physical() {
            result += get_size_of_field(s,f,depth);
         };
      };
   };
   get_size_in_bits(s : any_struct) : uint is {
      result = get_size_in_bits_internal(s,0);
   };
   div_round_up(x : int(bits:*), y : int) : int(bits:*) is {
      result = (x + y - 1) / y;
   };
   
   // Used in VT to print the name of the the address map field
   // In oredr to distinguish between address maps in the "maps window"
   get_field_name(parent : base_struct, field : base_struct, 
    field_type : string) : string is {
      var field_list : list of rf_field = 
      rf_manager.get_exact_subtype_of_instance(parent).get_fields().all(
          it.get_type()==rf_manager.get_type_by_name(field_type));
      var field_idx := field_list.first_index(field==it.get_value(parent).get_value().unsafe());
      if  field_idx != UNDEF {
         result = field_list[field_idx].get_name();
      };
   };
   
   visualize_maps() is empty;
   
   
   
   // list of byte -> hex string
   // Couln't use the hex() since it 
   // (I think that i'am inventing the wheel here)
   num2hex(data : vr_ad_data_t, width : uint) : string is {
      var digit_list : list of string;
      repeat {
         digit_list.add(num2hex[data%16]);
         data /= 16;
      } until data == 0;
      result = str_join(digit_list.reverse(),"");
      result = append(str_repeat("0",width * 2-str_len(result)),result);
   };
   num2bin(data : vr_ad_data_t, width : uint) : string is {
      var digit_list : list of string;
      repeat {
         digit_list.add(num2hex[data%2]);
         data /= 2;
      } until data == 0;
      result = str_join(digit_list.reverse(),"");
      result = append(str_repeat("0",width * 8-str_len(result)),result);
   };
   init() is also {
      num2hex =  {"0";"1";"2";"3";"4";"5";"6";"7";"8";"9";"a";"b";"c";"d";"e";"f"};
   };
};

#ifdef VR_AD_ON_DEMAND_STATIC_INFO {

extend vr_ad_manager {
    //this is a much cheaper way to save register-reset value than by 
    //creating an extension to a vr_ad_reg method
    all_reg_field_names:list (key:it) of string;
    all_reg_field_reset_vals:list of string;
    
    //and these lists are for caching registers reset_values (the part determined by the def_reg macro)
    all_reg_kinds:list (key:it) of vr_ad_reg_kind;
    all_reg_reset_vals:list of vr_ad_data_t;
};

};--#ifdef


extend sys {
   post_generate() is also {
      global.vr_ad_manager.set_sys_logger_need_update(TRUE);
   };
};

extend vr_ad_base {
  
                          
    package pre_access_internal(direction : vr_ad_rw_t) is {
        pre_access(direction);
   };
   
   // Called immediatly after update() and fetch()
   package post_access_internal(direction : vr_ad_rw_t) is {
      emit access;
      post_access(direction);
   };
   
   package is_msgs_active() : bool is {
      result = TRUE;
   };
   --======================================================================
   -- Possible Update
   --======================================================================
   possible_update_body(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte, parent : vr_ad_group, add : bool) is empty;
   
    // Possible Update
   possible_update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is {
      possible_update_body(addr, data, mask, NULL, TRUE);
   };
   
   // Remove Possible Update
   remove_possible_update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is {
      possible_update_body(addr, data, mask, NULL, FALSE);
   };
   
   --======================================================================
   -- END Possible Update
   --======================================================================
   
   // Wrap reading from the e model
   package fetch_wrap(addr : vr_ad_addr_t, size : uint, 
    parent : vr_ad_group,  do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) : list of byte is {
      update_access_info(FETCH,addr,{},{},parent);
      print_msgs = print_msgs and is_msgs_active();
      if do_side_effect {
         // pre_access hook
         pre_access_internal(READ);
      };
                          
      if me is a vr_ad_map (m) { 
                          var raw_access_address := addr;
                          addr &= m.get_address_mask();    
                          };

                          
      result = fetch_body(addr,size,parent,do_side_effect,print_msgs, node_info);
      
      if do_side_effect {
         // post_access hook, side effect and coverage
         post_access_internal(READ);
      };
   };
   
   // Wrap reading and comparing from the e model
   package compare_and_update_wrap(addr : vr_ad_addr_t, data : list of byte, 
    parent : vr_ad_group,  do_side_effect : bool, 
    print_msgs : bool, do_update : bool, node_info : vr_ad_node_static_info) : bool is {
      update_access_info(COMPARE,addr,data,{},parent);
      print_msgs = print_msgs and is_msgs_active();
      if do_side_effect {
         // pre_access hook
         pre_access_internal(READ);
      };
      
        if me is a vr_ad_map (m) { 
                          var raw_access_address := addr;
                          addr &= m.get_address_mask();                    
                          };
       

      result = compare_and_update_body(addr,data,parent,do_side_effect,print_msgs, do_update, node_info);
      
      if do_side_effect {
         // post_access hook, side effect and coverage
         post_access_internal(READ);
      };
   };
   
   // Wrap updating the e model
   package update_wrap(addr: vr_ad_addr_t,data :  list of byte, 
    user_mask : list of byte,  parent : vr_ad_group, 
    do_side_effect : bool, print_msgs : bool, node_info : vr_ad_node_static_info) is {
      update_access_info(UPDATE,addr,data,user_mask,parent);
      print_msgs = print_msgs and is_msgs_active();
      if do_side_effect {
         // pre_access hook
         pre_access_internal(WRITE);
      };
     if me is a vr_ad_map (m) { 
                          var raw_access_address := addr;
                          addr &= m.get_address_mask();    
                          };
      
                        
      update_body(addr,data,user_mask,parent,do_side_effect,print_msgs, node_info);
      
      if do_side_effect {
         // post_access hook, side effect and coverage
         post_access_internal(WRITE);
      };
   };
   // Reading from the e model - body
   package fetch_body(addr : vr_ad_addr_t, size : uint, 
    parent : vr_ad_group, do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) : list of byte is undefined;
   
   // Reading and comparing from the e model - body
   package compare_and_update_body(addr : vr_ad_addr_t, data : list of byte, 
    parent : vr_ad_group,  do_side_effect : bool, 
    print_msgs : bool, do_update : bool, node_info : vr_ad_node_static_info) : bool is undefined;
   
   // Updating the e model - body
   package update_body(addr: vr_ad_addr_t,
    data :  list of byte, mask : list of byte, parent : vr_ad_group, 
    do_side_effect : bool, print_msgs : bool, node_info : vr_ad_node_static_info) is undefined;
   
   // notify all observers by calling their indirect_access() method
   package notify(direction : vr_ad_rw_t) is undefined;
   
   // update parent item 
   package update_parent_ad(ad_item : vr_ad_base) is undefined;
   
   fetch(addr : vr_ad_addr_t, size : uint) : list of byte is {
        result = fetch_wrap(addr, size, NULL, TRUE, vr_ad_manager.print_messages[0],NULL);
   };
   
   compare_and_update(addr : vr_ad_addr_t, data : list of byte) : bool is {
      result = compare_and_update_wrap(addr, data, NULL, TRUE,  
                          vr_ad_manager.print_messages[2], TRUE, NULL);
   };
   fetch_and_compare(addr : vr_ad_addr_t, data : list of byte) : bool is {
      result = compare_and_update_wrap(addr, data, NULL, TRUE, TRUE, FALSE, NULL);
   };
   
   update(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is {
        update_wrap(addr,data,mask,NULL ,TRUE,vr_ad_manager.print_messages[1],NULL);
   };
    
   update_backdoor(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte) is {
       var no_mask     : vr_ad_node_static_info;
                          
       no_mask = new vr_ad_node_static_info with {
           .wmask = ~0;
           .rmask = ~0;
       };
       
       update_wrap(addr,data,mask,NULL ,TRUE,TRUE,no_mask);
   };
   
   readmem(file_name : string, file_type : string, start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t, file_start_addr : vr_ad_addr_t, file_end_addr : vr_ad_addr_t) is {
      var s : list of string;
      var addr : vr_ad_addr_t;
      var data : list of byte;
      for each line (l) in file file_name { 
         s.clear();
         data.clear();
         // check empty line or comment sign
         if l ~ "/^\s*([^\/\-\#]*)/" and $1 != "" {
            s = str_split($1," ");
            if s[0] ~ "/@(.*)/" {
               addr = append(file_type,$1).as_a(vr_ad_addr_t);
               compute s.pop0();
            };
            for each (b) in s {
               if b ~ "/[-/#]/" { // Commnt
                  break;
               };
               if b != "" {
                  data.add(pack(packing.low,append(file_type,b).as_a(vr_ad_data_t))[0..get_width()-1]);
               };
            };
         };
         if addr >= file_start_addr {
            update(start_addr+addr-file_start_addr,data,{});
         };
         addr += s.size();
         if addr > file_end_addr {
            return;
         };
      }; 
   };
   
   
   dumpmem(file_name : string,file_type : string,start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t) is {
      var l : list of byte =  
      fetch_body(start_addr,(end_addr - start_addr)*get_width(),NULL,FALSE,FALSE,NULL);
      var lod      : list of string;
      var ldata    : list of byte;
      var cur_line : string;
      var cur_addr : vr_ad_addr_t;
      var f : file = files.open(file_name, "a", "txt file"); 
      for each (b) in l {
         ldata.add(b);
         if (index + 1) % get_width() == 0 {
            case file_type {
               "0x" : {
                  lod.add(global.vr_ad_manager.num2hex(pack(packing.low,ldata),get_width()));
               };
               "0b" : {
                  lod.add(global.vr_ad_manager.num2bin(pack(packing.low,ldata),get_width()));
               };
            };
            ldata.clear();
            if (index + 1) % (8*get_width()) == 0 or index == l.size()-1 {
               cur_addr = start_addr + index/get_width() - (lod.size() - 1);
               cur_line = append("@",global.vr_ad_manager.num2hex(cur_addr,4)," ",str_join(lod," "));
               
               files.write(f, cur_line);
               lod.clear();
            };
         };
      };
      files.close(f);
   };
   
   dumpmemh(file_name : string,start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t) is {
      dumpmem(file_name,"0x",start_addr,end_addr);
   };
   
   dumpmemb(file_name : string,start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t) is {
      dumpmem(file_name,"0b",start_addr,end_addr);
   };
   
   readmemh(file_name : string,start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t, file_start_addr : vr_ad_addr_t, 
    file_end_addr : vr_ad_addr_t) is {
      readmem(file_name,"0x",start_addr,end_addr,file_start_addr,file_end_addr);
   };
   
   readmemb(file_name : string,start_addr : vr_ad_addr_t, 
    end_addr : vr_ad_addr_t, file_start_addr : vr_ad_addr_t, 
    file_end_addr : vr_ad_addr_t) is {
      readmem(file_name,"0b",start_addr,end_addr,file_start_addr,file_end_addr);
   };
   
   update_access_info(kind : vr_ad_access_t, offset : vr_ad_addr_t, 
    data : list of byte, mask : list of byte, parent : vr_ad_group) is empty;
   
   has_width() : bool is undefined;
   
   get_width() : uint is undefined;
   
   // Get access Path
   get_access_path() : list of vr_ad_group is {
      var parent : vr_ad_group = get_access_parent();
      if parent != NULL {
         result.add(parent);
         result.add(parent.get_access_path());
      };
   };
};


extend vr_ad_operation {
   
   init() is also {
      success = TRUE;
   };
   
   get_bfm_sd() : any_sequence_driver is {
      return 
      dest_driver == NULL ? driver.default_bfm_sd : dest_driver;
   };
   
   when MEM'op_mode vr_ad_operation {
      get_data() : vr_ad_data_t is {
         return pack(packing.low,data);
      };
      get_lob_data() : list of byte is {
         return data;
      };
      set_data(rdata  : vr_ad_data_t) is {
         unpack(packing.low,rdata,data);
      };
      set_lob_data(rdata : list of byte) is {
         data.add(rdata.copy());
      };
      get_num_of_bytes() : vr_ad_addr_t is {
         if direction == READ {
            return num_of_bytes;
         } else {
            return data.size();
         };
      };
   };
   
   when REG'op_mode vr_ad_operation {
      get_reg() : vr_ad_reg_base is {
         result = reg;
      };
      get_data() : vr_ad_data_t is {
         return reg.read_reg_rawval();
      };
      get_lob_data() : list of byte is {
         return %{get_data()}[0..reg.get_size()-1];
      };
      set_data(rdata  : vr_ad_data_t) is {
         reg.write_reg_rawval(rdata);
      };
      set_lob_data(rdata : list of byte) is {
         // When updating back A READ operation
         if static_item != NULL and static_item is a vr_ad_reg and 
         rdata.size() < static_item.get_size() {
            if driver.chk_receive_enough_data {
               error("Reading operation ",me," - Failed\n",
                "\tNot enough data was received from ",
                get_bfm_sd(),".vr_ad_execute_op().\n\t(Expected ",
                static_item.get_size()," bytes but received only ",
                rdata.size(), " bytes)\n",
                "Constrain vr_ad_sequence_driver.chk_receive_enough_data to ",
                "disable this check");
            } else {
               rdata.resize(static_item.get_size(),TRUE,0,TRUE);
               set_success(FALSE);
            };
         };
         //if static_item != NULL and static_item is a vr_ad_reg (r) {           
          //   set_data(pack(r.get_packing_option(),rdata));
         //} else {
            set_data(pack(packing.high,rdata));      
         ///};
      };
      get_num_of_bytes() : vr_ad_addr_t is {
         return get_reg().get_size();
      };
   };
};

extend global {
    vr_ad_is_mapped : bool;
};
// vr_ad_group
extend vr_ad_group {
   
   // ascii report
   indent_report(indent : uint) is undefined;
   
   package get_next_node(addr : vr_ad_addr_t) : vr_ad_node is undefined; 
   
   init() is also {
      msg_on_off = TRUE;
   };
   
   // Returns the address width in bytes
   get_addr_width_in_bytes() : uint is {
      result = get_width();
   };
   
   has_width() : bool is {
      return TRUE;
   };
   
   get_width() : uint is {
      result = addressing_width_in_bytes;
   };
   
   // control printing messages
   set_msgs(b : bool) is {
      msg_on_off = b;
   };
   
   package is_msgs_active() : bool is also {
      result = msg_on_off;
   };
   
   
                          
    // write into the address map or the reg file
    package update_body(addr: vr_ad_addr_t,data :  list of byte, 
                        mask : list of byte, parent : vr_ad_group,
                        do_side_effect : bool, print_msgs : bool,
                        node_info : vr_ad_node_static_info) is {
              
      var cur_addr    : vr_ad_addr_t = addr;
      var start_next  : vr_ad_addr_t = addr;
      var empty_space : vr_ad_addr_t;
      var cur_data    : list of byte;
      var cur_node    : vr_ad_node;
      var min_idx     : vr_ad_addr_t;
      var max_idx     : vr_ad_addr_t;
                              
      cur_node = get_node_by_address(addr);
      if cur_node == NULL {
         cur_node = get_next_node(addr);
        if cur_node != NULL { 
            vr_ad_msg_info(MEDIUM, "Update unmapped",  me, "Accessing an unmapped address");
           };
      };
                          
      if print_msgs {
        if global.vr_ad_old_message() {
            message(MEDIUM, "Update ", short_name(), 
                          ", address: ", hex(addr), ", data: ", hex(data));
         };
          
         vr_ad_msg_info(HIGH, "Update", 
                          me, append("Update ", short_name(),
                          ", address: ",hex(addr), ", data: ", hex(data)));
      };
                          
      while cur_node != NULL and data.size() > 0 {
         // If there is a gap, need to cut the appropriat piece of data
         // The width should be taken from "me" (and not from the item).
         if cur_node.offset > start_next {
            // cut the data
            empty_space = (cur_node.offset-start_next)*get_width();
            min_idx = min(data.size(),empty_space);
            if min_idx == data.size() {break};
            data = data[min_idx..];
            if mask.size() > 0 {
               min_idx = min(data.size(),empty_space);
               mask = mask[min_idx..];
            };
            start_next = cur_node.offset;
         };
         // Note that we must consider different cases:
         // DATA:       |---------------------------------------->
         // NODE:            --NODE1--      --NODE2--
         // NODE:    --NODE1--                                 --NODE2--
         
         // max_idx:
         // The amount of data is the minimim of size_of_item*width 
         // (need to take care if start in the middle of item) or
         // what left in data - data.size().
         var tmp_offset : vr_ad_size_t = cur_node.offset_end - start_next+1;
         max_idx = 
           min(
           (tmp_offset) * get_width_of(cur_node.ad_item),
            data.size()) -1;
           
         if max_idx < data.size()-1 { 
             cur_data = data[0..max_idx];
         } else {
             cur_data = data;
         };
         cur_addr = start_next > cur_node.offset ? start_next - cur_node.offset : 0;
         update_access_node_offset(cur_node.offset);
         cur_node.ad_item.update_wrap(cur_addr, cur_data, 
          mask, me, do_side_effect, print_msgs, cur_node.static_info);
         
         if max_idx == data.size()-1 { 
             break;
         };
          
         data = data[max_idx+1..];
         if mask.size() > 0 {
            mask = mask[min(max_idx+1,mask.size())..];
         };
         start_next = cur_node != NULL ? cur_node.offset_end+1 : 0;
         cur_node = get_next_node(cur_node.offset);
      };
   };
   
   
   package fetch_body(addr : vr_ad_addr_t, len : uint, 
    parent : vr_ad_group, do_side_effect : bool, 
    print_msgs : bool, node_info : vr_ad_node_static_info) : list of byte is {
       
      var cur_addr  : vr_ad_addr_t = addr;
      var last_addr : vr_ad_addr_t = addr;
      var cur_size  : int(bits:*);
      var cur_node  : vr_ad_node;
      var pad_holes : int;
      var f_list    : list of byte;
          
      cur_node = get_node_by_address(addr);
      if cur_node == NULL {
        cur_node = get_next_node(addr);
        if cur_node != NULL { 
           vr_ad_msg_info(MEDIUM, "Fetch unmapped",  me, "Accessing an unmapped address");
         };
      };
      
      if print_msgs {
        if global.vr_ad_old_message() {
        message(HIGH, "Fetch ", short_name(),
                          ", address: ",hex(addr));
         };
        
         vr_ad_msg_info(HIGH, "Fetch", me, 
                        append("Fetch ",short_name(),
                               ", address: ",hex(addr)));  
      };
      
                          
      while cur_node != NULL and result.size() < len {
         if cur_node.offset > last_addr {
            if result.size() < len {
                pad_holes = 
                  min((cur_node.offset - last_addr) * get_width(),
                      len - result.size());
                //pad the result with zeros
                result.resize(result.size() + pad_holes,TRUE,0,TRUE);
            };
            if result.size() >= len {break};
            last_addr = cur_node.offset;
         };
         cur_addr = last_addr > cur_node.offset ? last_addr - cur_node.offset: 0;
         cur_size = min(len - result.size(),
          (cur_node.offset_end-last_addr+1)*get_width_of(cur_node.ad_item));
         update_access_node_offset(cur_node.offset);
         f_list = cur_node.ad_item.fetch_wrap(cur_addr, cur_size, me, 
           do_side_effect, print_msgs,cur_node.static_info);
         if f_list.size() < cur_size {
            f_list.resize(cur_size,TRUE,0,TRUE);
         };
         result.add(f_list);
         
         if result.size() >= len {
             break;
         };
          
         last_addr = cur_node.offset_end+1;
         cur_node = get_next_node(cur_node.offset);
      };
      
      // Pad the end if needed
      if result.size() < len {
         pad_holes = min(len-result.size(),(get_size()-last_addr)*get_width());
         result.resize(result.size()+pad_holes,TRUE,0,TRUE);
      };
      if print_msgs {
        if global.vr_ad_old_message() {
           message(MEDIUM, "Fetch ", short_name(),
                          ", address: ",hex(addr),", data: ",hex(result)); 
        };
          
         vr_ad_msg_info(HIGH, "Fetch", me, 
                        append("Fetch ",short_name(),
                               ", address: ",hex(addr),", data: ",hex(result)));
      };
   };
   
   compare_and_update_body(addr : vr_ad_addr_t, data : list of byte, 
                          parent : vr_ad_group, do_side_effect : bool, 
                          print_msgs : bool,    do_update : bool, 
                          node_info : vr_ad_node_static_info) : bool is {
      var cur_addr    : vr_ad_addr_t = addr;
      var start_next  : vr_ad_addr_t = addr;
      var empty_space : vr_ad_addr_t;
      var cur_data    : list of byte;
      var cur_node    : vr_ad_node;
      var min_idx     : vr_ad_addr_t;
      var max_idx     : vr_ad_addr_t;
      result = TRUE;
   
      
      cur_node = get_node_by_address(addr);
      if cur_node == NULL {
         cur_node = get_next_node(addr);
        if cur_node != NULL {
            vr_ad_msg_info(MEDIUM, "Compare unmapped",  me, "Accessing an unmapped address");
        };
     };
                             
      if print_msgs {
         message(MEDIUM, append("Compare ", short_name(),
                          ", address: ",hex(addr), ", data: ",hex(data))); 

         vr_ad_msg_info(HIGH, "Compare", me, 
                        append("Compare ",short_name(),
                               ", address: ",hex(addr), ", data: ",hex(data)));
        };
                          
                          
      while cur_node != NULL and data.size() > 0 {
         // If there is a gap, need to cut the appropriat piece of data
         // The width should be taken from "me" (and not from the item).
         if cur_node.offset > start_next {
            // cut the data
            empty_space = (cur_node.offset-start_next)*get_width();
            min_idx = min(data.size(),empty_space);
            if min_idx == data.size() {break};
            data = data[min_idx..];
            start_next = cur_node.offset;
         };
         // max_idx:
         // The amount of data is the minimim of size_of_item*width 
         // (need to take care if start in the middle of item) or
         // what left in data - data.size().
         var tmp_offset : vr_ad_size_t = cur_node.offset_end - start_next+1;
         max_idx = 
           min(
           (tmp_offset) * get_width_of(cur_node.ad_item),
            data.size()) -1;
          
         if max_idx < data.size()-1 { 
             cur_data = data[0..max_idx];
         } else {
             cur_data = data;
         };
          
         cur_addr = start_next > cur_node.offset ? start_next - cur_node.offset : 0;
         update_access_node_offset(cur_node.offset);
         result = cur_node.ad_item.compare_and_update_wrap(cur_addr, cur_data, 
          me, do_side_effect, print_msgs, do_update, cur_node.static_info) and result;
         
         if max_idx == data.size()-1 { 
             break;
         };
          
         data = data[max_idx+1..];
         start_next = cur_node != NULL ? cur_node.offset_end+1 : 0;
         cur_node = get_next_node(cur_node.offset);
      };
   };
   
   // add item to the group
   add_with_offset(offset : vr_ad_addr_t,ad_item : vr_ad_base ) is only {
      add_with_offset_internal(offset,ad_item);
   };
   
   package add_with_offset_internal(offset : vr_ad_addr_t,
    ad_item : vr_ad_base ) is {
      ad_item.update_parent_ad(me);
      if calculate_size_when_adding {
           // in this mode, vr_ad_map.size is not constrained in advance.
           // when adding an item to it - we extend the size (if required)
           me.size = max (me.size, offset + ad_item.get_size());
       };
                              
      compute check_overlapping(offset,ad_item);
      var addr_width := get_addr_width_in_bytes();
      var node : vr_ad_node = new vr_ad_node with {
         .offset = offset;
         .size = ad_item is a vr_ad_reg ? 
           global.vr_ad_manager.div_round_up(ad_item.get_size() , addr_width) : 
           ad_item.get_size() ;
         .ad_item = ad_item;
         .offset_end = offset + .size - 1;
      };
         
      var last_node := ad_nodes.last(TRUE);
      if last_node != NULL and last_node.offset > node.offset {
         ad_nodes.insert(ad_nodes.first_index(.offset>node.offset),node);
      } else {
         ad_nodes.add(node);
      };
      if p_ad is not empty {
         add_item_to_parent(ad_item,offset,TRUE);
      };
   };
   
   // Returns the address node list of all addressable items 
   get_nodes() : list of vr_ad_node is { 
      for each (n) in ad_nodes {
         result.add(n);
      };
   };
   
   // Returns all addressable item nodes in me (recursively)
   get_all_nodes() : list of vr_ad_node is {
        var addr_width := get_addr_width_in_bytes();
        for each (node) in ad_nodes {
            var tnode : vr_ad_node;
            tnode = node.copy();
            result.add(tnode);
            if node.ad_item is a vr_ad_group (g) {
                var group_items := g.get_all_nodes();
                for each (gn) in group_items {
                    gn.offset += node.offset;
                    gn.offset_end += node.offset;
                    gn.depth  += 1;
                }; 
                result.add(group_items);
            };
        };
   };
   
   // get all nodes between addresses
   get_all_nodes_in_range(min_addr : vr_ad_addr_t, max_addr : vr_ad_addr_t) : 
     list of vr_ad_node is {
      var cur_node : vr_ad_node = get_node_by_address(min_addr);
      if cur_node == NULL {
         cur_node = get_next_node(min_addr); 
         if cur_node == NULL { return result };
      };
      repeat {
         if cur_node.offset + cur_node.size > min_addr and 
         cur_node.offset <= max_addr {
            result.add(cur_node);
            if cur_node.ad_item is a vr_ad_group (g) {
               result.add(g.get_all_nodes_in_range(
                min_addr > cur_node.offset ? min_addr - cur_node.offset : 0,
                max_addr - cur_node.offset));
            };
         };
         cur_node = get_next_node(cur_node.offset);
      } until cur_node == NULL;
   };
   
   // get reg file by address
   get_reg_file_by_address(addr : vr_ad_addr_t) : vr_ad_reg_file is {
      var cur_node : vr_ad_node;
      cur_node = get_node_by_address(addr);
      if cur_node != NULL {
         if cur_node.ad_item is a vr_ad_reg_file (f){
            result = f;
         } else if cur_node.ad_item is a vr_ad_group (g) {
            result = g.get_reg_file_by_address(addr-cur_node.offset);
         };
      };
   };
   
   // get items by address
   get_by_address(addr : vr_ad_addr_t) : vr_ad_base is {
      var cur_node : vr_ad_node = get_node_by_address(addr);
      result = cur_node == NULL ? NULL : cur_node.ad_item;
   };
   
   // Returns whether the address is occupide by an addressable item
   is_used(addr : vr_ad_addr_t) : bool is {
      var cur_node : vr_ad_node = get_node_by_address(addr);
      result = cur_node == NULL ? FALSE : TRUE;
   };
   
   // get a register by address
   get_reg_by_address(addr : vr_ad_addr_t) : vr_ad_reg is {
      var cur_node : vr_ad_node;
      cur_node = get_node_by_address(addr);
      if cur_node != NULL {
         if cur_node.ad_item is a vr_ad_reg (r){
            result = r;
         } else if cur_node.ad_item is a vr_ad_group (g) {
            result = g.get_reg_by_address(addr-cur_node.offset);
         };
      };
   };
   
   // get address of instance
   get_address_by_instance(ad_item : vr_ad_base) : list of vr_ad_addr_t is {
      for each (n) in ad_nodes {
         if n.ad_item == ad_item {
            result.add(n.offset)
         } else {
            if n.ad_item is a vr_ad_group (g) {
               result.add(g.get_address_by_instance(ad_item).apply((it+n.offset).as_a(vr_ad_addr_t)));
            };
         };
      };
   };

   // get all registers of the specified kind
   get_regs_by_kind(kind : vr_ad_reg_kind) : list of vr_ad_reg is {
      for each (n) in ad_nodes {
         if n.ad_item is a vr_ad_reg (r) and r.kind == kind { 
            if not result.has(it == r) {
               result.add(r)
            };
         } else {
            if n.ad_item is a vr_ad_group (g) {
               result.add(g.get_regs_by_kind(kind));
            };
         };
      };
   };
   
   // get a register by its kind, if there are more than one register
   // of the same kind, an error will be issued
   get_reg_by_kind(kind : vr_ad_reg_kind) : vr_ad_reg is {
      var result_list : list of vr_ad_reg = get_regs_by_kind(kind);
      if result_list.size() == 1 {
         result = result_list[0];
      } else {
          error("Register kind ",kind," not exist or not unique in ",me,
          " cannot perform get_reg_by_kind()");
      };
   };
   
   // get all register files of the specified kind
   get_reg_files_by_kind(kind : vr_ad_reg_file_kind) : 
     list of vr_ad_reg_file is {
      for each (n) in ad_nodes {
         if n.ad_item is a vr_ad_reg_file (f) and f.kind == kind {
            if not result.has(it == f) {
               result.add(f);
            };
         } else {
            if n.ad_item is a vr_ad_group (g) {
               result.add(g.get_reg_files_by_kind(kind));
            };
         };
      };
   };
   
   // get a register file by its kind, if there are more than one register file
   // of the same kind, an error will be issued
   get_reg_file_by_kind(kind : vr_ad_reg_file_kind) : vr_ad_reg_file is {
      var result_list : list of vr_ad_reg_file = get_reg_files_by_kind(kind);
      if result_list.size() == 1 {
         result = result_list[0];
      } else {
          error("Register file kind ",kind," does not exist or is not unique in ",me,
          " cannot perform get_reg_file_by_kind()");
      };
   };
   
   // update parent item
   package update_parent_ad(ad_item : vr_ad_base) is {
      if not p_ad.has(it == ad_item) {
         p_ad.add(ad_item);
      };
   };
   
   get_parents() : list of vr_ad_base is {
      result = p_ad;
   };
   
   
   // update the observer
   indirect_access(direction : vr_ad_rw_t, ad_item : vr_ad_base) is {
      out("Update Observer ",me," with ",direction," ",ad_item," - TBD");
   };
   
   // Reset 
   reset() is {
      for each (i) in ad_nodes {
         i.ad_item.reset();
      };
   };
   
   reset_severity(rst_kind : vr_ad_reset_severity_t) is {
      for each (i) in ad_nodes {
         i.ad_item.reset_severity(rst_kind);
      };
   };
    
   set_xz_aware() is {
       for each in ad_nodes {
           it.ad_item.set_xz_aware();
       };
   };
    
   unset_xz_aware() is {
       for each in ad_nodes {
           it.ad_item.unset_xz_aware();
       };
   }; 
   
   report() is only {
      var nodes : list of vr_ad_node = get_all_nodes();
      out("index\toffset\tsize\tname\tvalue");
      out("-----\t------\t----\t----\t-----");
       var no_rmask := new vr_ad_node_static_info with {
       .rmask = ~0;
      };
       for each (n) in nodes {
           if n.ad_item is a vr_ad_group {
               out(dec(index),"\t",hex(n.offset),"\t",dec(n.ad_item.get_size()),"\t",n.ad_item);
           } else {
              out(dec(index),"\t",hex(n.offset),"\t",dec(n.ad_item.get_size()),"\t",n.ad_item,"\t",
               hex(n.ad_item.fetch_wrap(0,n.size,NULL,FALSE,FALSE,no_rmask)));
              -- hex(n.ad_item.fetch(0,n.size)));
           };
      };
   };
   package check_overlapping(offset : vr_ad_addr_t,ad_item : vr_ad_base) : bool is {
      var addr_width := get_addr_width_in_bytes();
       
      var item_size : int(bits:*) = 
        ad_item is a vr_ad_reg ? 
        global.vr_ad_manager.div_round_up(ad_item.get_size() , 
         addr_width) :  ad_item.get_size() ;  
      
      // Check overlapping of items
      var last_node := ad_nodes.last(TRUE);
      // Optimization, usaully regs are inserted by increment offset
      if (last_node != NULL and offset <= last_node.offset_end) {  
         if ad_nodes.has(
          (.offset_end >= offset and .offset <= offset+item_size-1)) {
            indent_report(0);
            error("Overlapping: cannot add: ",ad_item,
             "(offset:",offset,",size:",ad_item.get_size(),") to: ",me);
         };
      };
      // Check exit from size limits
      if get_size() - offset - item_size < 0 {
         if get_size() == 0 {
            error("Size of ",me," is 0.\n ",
             "Constrain the size to the appropriate value"); 
         } else {
            indent_report(0);
            error("Exceeds the size limit: cannot add: ",ad_item,
             "(offset:",offset,",size:",ad_item.get_size(),") to: ",me,
             "(size:",get_size(),")");
         };
      };
      
      result = TRUE;
   };
   
   get_item_width(size : uint, addr_width : uint) : uint is {
      result = div_round_up(size,addr_width);
   };
   
   // If you add_with_offset a reg_file but later you add another
   // register to the register file, all the hirarchy must be updated
   // with the new register.
   // If you have a map in another map, the first map does not need
   // to be updated but only to call the add_item_to_parent of its p_ad.
   // For that I used the extra flag is_first
   add_item_to_parent(ad_item : vr_ad_base, addr : vr_ad_addr_t, 
   is_first : bool) is empty;
   
   
   // ascii report with indentations
   indent_report(indent : uint) is only {
      if indent == 0 {
         var ad_item_report : string = append(me, " Report:");
         out(ad_item_report);
         out(str_repeat("=",str_len(ad_item_report)));
      };
      for each (i) in ad_nodes {
         out(str_repeat(" ",indent*2),i.ad_item,"(offset: ",i.offset,
         ",size: ",i.ad_item.get_size(),")");
         if i.ad_item is a vr_ad_group (map) {
            map.indent_report(indent+1);
         }; 
      };
   };
   
   get_nodes_by_instance(ad_item : vr_ad_base) : list of vr_ad_node is {
      for each (n) in ad_nodes {
         if n.ad_item == ad_item {
            result.add(n)
         } else {
            if n.ad_item is a vr_ad_group (g) {
               result.add(g.get_nodes_by_instance(ad_item));
            };
         }; 
      };
   };
   
   // get node by address, return only the node that starts at 'addr' or
   // 'addr' falls inside the node's item
   get_node_by_address(addr : vr_ad_addr_t) : vr_ad_node is {
      if ad_nodes.key_exists(addr) {
         result = ad_nodes.key(addr);
      } else {
         result = ad_nodes.first(.offset < addr and .offset_end >= addr);
      };
   };
   
   get_node_by_address_r(addr : vr_ad_addr_t) : vr_ad_node is {
      var i := get_node_by_address(addr);
      if i != NULL {
         var node_addr : vr_ad_addr_t = i.offset;
         if i.ad_item is a vr_ad_group (g) {
            result = g.get_node_by_address_r(addr-i.offset);
         } else {
            result = i.copy();
            result.offset = 0;
         };
         if result != NULL {
             result.offset += node_addr;
         };
      };
   };

   
   get_by_address_r(addr : vr_ad_addr_t) : vr_ad_base is {
      var cur_node : vr_ad_node = get_node_by_address_r(addr);
      result = cur_node == NULL ? NULL : cur_node.ad_item;
   };
   
   // Update parents about the item remove
   remove_update(ad_item : vr_ad_base,g : vr_ad_group ) is {
      for each (p) in p_ad {
         p.as_a(vr_ad_group).remove_update(ad_item, g);
      };
   };
   
   // Remove an item from a group
   remove(ad_item : vr_ad_base)  is {
      var n : vr_ad_node;
      var nodes_size : uint = ad_nodes.size() - 1;
      for i from ad_nodes.size() - 1 down to 0 {
         n = ad_nodes[i];

         if n.ad_item == ad_item {
            ad_nodes.delete(i);
         } else {
            if n.ad_item is a vr_ad_group (g) {
               g.remove(ad_item);
            };
         };
      };
      remove_update(ad_item, me);
   };
   
   // Check if a path exists to the item in the specified address
   is_path_exists(addr : vr_ad_addr_t, ad_item : vr_ad_base) : bool is {
      var group : vr_ad_group = me;
      var cur_node : vr_ad_node;
      var end_loop : bool;
      repeat {
         cur_node = group.get_node_by_address(addr);
         if cur_node == NULL {
            end_loop = TRUE;
            result = FALSE;
         } else if cur_node.ad_item == ad_item {
            end_loop = TRUE;
            result =  TRUE;
         } else {
            group = cur_node.ad_item.as_a(vr_ad_group);
            assert group != NULL;
            addr -= cur_node.offset;
         };
      } until end_loop;
   }; 
   
   // get next item (of vr_ad_base) from ad_nodes list
   // (ad_nodes is a key list of offsets)
   package get_next_node(addr : vr_ad_addr_t) : vr_ad_node is {
      var idx : uint;
      if ad_nodes.key_exists(addr) {
         idx = ad_nodes.key_index(addr);
         idx += 1;
         if idx < ad_nodes.size() {
            result = ad_nodes[idx];
         };
      } else {
         result = ad_nodes.first(.offset > addr);
      };
   };
   
   get_width_of(ad_item : vr_ad_base) : vr_ad_addr_t is {
      if ad_item.has_width() {
         result = ad_item.get_width();
      } else {
         result = get_width();
      };
   };
   
   //-------------------------------------------------
   // write_backdoor()
   // Write backdoor to the HDL
   //-------------------------------------------------
   write_backdoor(addr : vr_ad_addr_t, data : list of byte, mask : bool = FALSE) is {
      var cur_addr : vr_ad_addr_t;
      var start_next : vr_ad_addr_t = addr;
      var cur_data : list of byte;
      var max_idx  : vr_ad_addr_t;
      var min_idx  : vr_ad_addr_t;
      var cur_node : vr_ad_node;
      
      cur_node = get_node_by_address(addr);
      if cur_node == NULL {
         cur_node = get_next_node(addr);
      };
      
      while cur_node != NULL and data.size() > 0 {
         // If there is a gap, need to cut the appropriat piece of data
         // The width should be taken from "me" (and not from the item).
         if cur_node.offset > start_next {
            // cut the data            
            min_idx = min(data.size(),(cur_node.offset-start_next)*get_width());
            if min_idx == data.size() {break};
            data = data[min_idx..];
            start_next = cur_node.offset;
         };
         // Note that we must consider different cases:
         //ADDR SPACE |--------------------------------------------------|
         //WRITE DATA:  |---------------------------------------->
         //NODES OP1:         --NODE1--      --NODE2--
         //NODES OP2:  --NODE1--                                 --NODE2--
         
         // max_idx:
         // The amount of data is the minimim of 
         // o The size of the item in bytes
         //   We take care of the case that we start writing in the middle 
         //   of the item
         // o The data that was not written yet: data.size().
         var tmp_offset : vr_ad_size_t = cur_node.offset_end - start_next+1;
         max_idx = 
           min(
           (tmp_offset) * get_width_of(cur_node.ad_item),
            data.size()) -1;
             
         cur_data = data[0..max_idx];
         cur_addr = start_next > cur_node.offset ? start_next - cur_node.offset : 0;
         cur_node.ad_item.write_backdoor(cur_addr,cur_data,mask);
         data = data[max_idx+1..];
         start_next = cur_node != NULL ? cur_node.offset_end+1 : 0;
         cur_node = get_next_node(cur_node.offset);
      };
   };
   // Read backdoor from the HDL
   read_backdoor(addr : vr_ad_addr_t, len : vr_ad_addr_t) : list of byte is {
      var cur_addr  : vr_ad_addr_t = addr;
      var last_addr : vr_ad_addr_t = addr;
      var cur_size  : int(bits:*) = len;
      var cur_node  : vr_ad_node;
      var pad_holes : int;
      var f_list    : list of byte;
      
      cur_node = get_node_by_address(addr);
      if cur_node == NULL {
         cur_node = get_next_node(addr);
      };
      
      while cur_node != NULL and result.size() < len {
         if cur_node.offset > last_addr {
            if result.size() < len {
                pad_holes = 
                  min((cur_node.offset - last_addr) * get_width(),
                      len - result.size());
                //pad the result with zeros
                result.resize(result.size() + pad_holes,TRUE,0,TRUE);
            };
            if result.size() >= len {break};
            last_addr = cur_node.offset;
         };
         
         cur_addr = last_addr > cur_node.offset ? last_addr -  cur_node.offset: 0;
         cur_size = min(len - result.size(),
          (cur_node.offset_end-last_addr+1)*get_width_of(cur_node.ad_item));
         f_list = cur_node.ad_item.read_backdoor(cur_addr, cur_size); 
         if f_list.size() < cur_size {
            f_list.resize(cur_size,TRUE,0,TRUE);
         };
         result.add(f_list);
         
         last_addr = cur_node.offset_end+1;
         cur_node = get_next_node(cur_node.offset);
      }; 
      
      // Pad the end if needed
      if result.size() < len {
         pad_holes = min(len-result.size(),(get_size()-last_addr)*get_width());
         result.resize(result.size()+pad_holes,TRUE,0,TRUE);
      };
   };
   
   // Set wmask for accessing from a specific map
   set_wmask(addr : vr_ad_addr_t, wmask : vr_ad_data_t) is {
      var node : vr_ad_node = ad_nodes.key(addr);
      assert node != NULL;
      var cur_reg : vr_ad_reg = node.ad_item.as_a(vr_ad_reg);
      assert cur_reg != NULL;
      if node.static_info == NULL {
         node.static_info = new vr_ad_node_static_info with {
            .rmask = cur_reg.static_info.rmask;
            .rcmask = cur_reg.static_info.rcmask;
             .w1c_mask = cur_reg.get_w1c_mask();
            .reset_value = cur_reg.static_info.reset_value;
         };
      };
      node.static_info.wmask = wmask;
   };
   
   // Set rmask for accessing from a specific map
   set_rmask(addr : vr_ad_addr_t, rmask : vr_ad_data_t) is {
      var node : vr_ad_node = ad_nodes.key(addr);
      assert node != NULL;
      var cur_reg : vr_ad_reg = node.ad_item.as_a(vr_ad_reg);
      assert cur_reg != NULL;
      if node.static_info == NULL {
         node.static_info = new vr_ad_node_static_info with {
            .wmask = cur_reg.static_info.wmask;
            .rcmask = cur_reg.static_info.rcmask;
             .w1c_mask = cur_reg.get_w1c_mask();
            .reset_value = cur_reg.static_info.reset_value;
         };
      };
      node.static_info.rmask = rmask;
   };
   
   // Set rcmask for accessing from a specific map
   set_rcmask(addr : vr_ad_addr_t, rcmask : vr_ad_data_t) is {
      var node : vr_ad_node = ad_nodes.key(addr);
      assert node != NULL;
      var cur_reg : vr_ad_reg = node.ad_item.as_a(vr_ad_reg);
      assert cur_reg != NULL;
      if node.static_info == NULL {
         node.static_info = new vr_ad_node_static_info with {
            .wmask = cur_reg.static_info.wmask;
            .rmask = cur_reg.static_info.rmask;
            .w1c_mask = cur_reg.static_info.w1c_mask;
            .reset_value = cur_reg.static_info.reset_value;
         };
      };
      node.static_info.rcmask = rcmask;
   };
   
   short_name() : string is {
      return  msg_str;
   };
   
   set_short_name(str : string) is {
      msg_str = str;
   };
   
   update_access_info(kind : vr_ad_access_t, offset : vr_ad_addr_t, 
    data : list of byte, mask : list of byte, parent : vr_ad_group) is {
      access_kind   = kind;
      access_offset = offset;
      access_data   = data;
      access_mask = mask;
      access_path   = parent;
   };
   
   get_access_kind() :  vr_ad_access_t is {
      result = access_kind;
   };
   
   get_access_offset() :  vr_ad_addr_t is {
      result = access_offset;
   };
   
   get_access_data() :  list of byte is {
      result = access_data;
   };
   
   get_access_parent() :  vr_ad_group is {
      result = access_path;
   };
   
   get_access_mask() : list of byte is {
      result = access_mask;
   };
   
   get_access_node_offset() : vr_ad_addr_t is {
      result = cur_node_offset;
   };
   
   update_access_node_offset(offset : vr_ad_addr_t) is {
      cur_node_offset = offset;
   };
   --======================================================================
   -- Possible Update
   --======================================================================
      // Possible Update - Body 
   possible_update_body(addr: vr_ad_addr_t,data :  list of byte, 
    mask : list of byte, parent : vr_ad_group, add : bool) is {
      var cur_addr    : vr_ad_addr_t = addr;
      var start_next  : vr_ad_addr_t = addr;
      var empty_space : vr_ad_addr_t;
      var cur_data    : list of byte;
      var cur_node    : vr_ad_node;
      var min_idx     : vr_ad_addr_t;
      var max_idx     : vr_ad_addr_t;
      
      update_access_info(POSSIBLE_UPDATE,addr,data,mask,parent);
       
       cur_node = get_node_by_address(addr);
       if cur_node == NULL {
          cur_node = get_next_node(addr);
       };
       
       while cur_node != NULL and data.size() > 0 {
         // If there is a gap, need to cut the appropriat piece of data
          // The width should be taken from "me" (and not from the item).
          if cur_node.offset > start_next {
             // cut the data
             empty_space = (cur_node.offset-start_next)*get_width();
             min_idx = min(data.size(),empty_space);
             if min_idx == data.size() {break};
             data = data[min_idx..];
             if mask.size() > 0 {
                min_idx = min(data.size(),empty_space);
                mask = mask[min_idx..];
             };
             start_next = cur_node.offset;
          };
          // Note that we must consider different cases:
          // DATA:       |---------------------------------------->
          // NODE:            --NODE1--      --NODE2--
          // NODE:    --NODE1--                                 --NODE2--
          
          // max_idx:
          // The amount of data is the minimim of size_of_item*width 
          // (need to take care if start in the middle of item) or
          // what left in data - data.size().
          max_idx = 
            min(
             (cur_node.offset_end - start_next+1) * get_width_of(cur_node.ad_item),
             data.size()) -1;
          
          cur_data = data[0..max_idx];
          cur_addr = start_next > cur_node.offset ? start_next - cur_node.offset : 0;
          update_access_node_offset(cur_node.offset);
          cur_node.ad_item.possible_update_body(cur_addr, cur_data, mask, me,add);
          data = data[max_idx+1..];
          if mask.size() > 0 {
             mask = mask[min(max_idx+1,mask.size())..];
          };
          start_next = cur_node != NULL ? cur_node.offset_end+1 : 0;
          cur_node = get_next_node(cur_node.offset);
       };
    };
    --======================================================================
   -- END Possible Update
   --======================================================================
};
};
'>
 
