* Copyright (c) 2015 Cadence Design Systems, Inc. All rights reserved worldwide.

  This tool creates coverage definitions for all register files in the 
   verification environment. Each register file instance gets a different 
   coverage instance (using "per_instance") and contains all coverage
   definitions of all its registers.
   
   For example, if you wrote the following register definition:
 
        reg_def  EX_ADDR EX_FILE 0 { 
           reg_fld resv       : uint(bits:1) : RW : 0;
           reg_fld faddr      : uint(bits:7) : RW : 0: cov;
        };
   
   The tool creates an equivalent coverage items in the register file:
   
        extend vr_ad_reg_file_inst_name : [EX_FILE0];
        extend EX_FILE0 vr_ad_reg_file {
                cover reg_access (inst_name == EX_FILE0) is also {
                        item ex_addr__faddr : uint (bits: 7) =
                            cur_reg.as_a(EX_ADDR vr_ad_reg).faddr
                            using when = ad_nodes[0].ad_item == cur_reg, no_collect;
                        cross direction, ex_addr__faddr using name = ex_addr____faddr;
                };
        };

   To use it:
   o Create the coverage definitions file: 
     1. Load all your e files
     2. Load the vr_ad_cov_tool.e file
     3. Generate the environment
     4. Call vr_ad_create_reg_files_cov() with the name of the destination file 
        as a parameter
     For example:
        % specman -c 'load my_env_top.e vr_ad_cov_tool.e;gen;
           vr_ad_create_reg_files_cov("reg_files_cover_defs.e") '
   o Load the created file with all your e files:
        % specview -p "load my_env_top.e reg_files_cover_defs.e;..."

   
   Notes:
   o The name of the new item is composed of the register name and the 
     register item name
   o In case of a list of registers, each register in the list gets a different
     coverage item and the name contains also an index
   o For each register file instance it creates an equivalent instance name.
     The instance name is composed of the register file kind and an index.
   o The instance name is used for collecting coverage per_instance
   o The created item is automatically crossed with the direction and only
     the cross is showed.
   o The tool automatically assigns the unique instance names to
     the register files.
   
<'
import vr_ad/e/vr_ad_top;

struct vr_ad_reg_cov_field {
    name   : string;
    type   : string;
    size   : uint;
    ignore : string;
};

struct vr_ad_processed_regs {
   name : string;
   idx  : uint;
};

struct vr_ad_reg_cov {
   reg_name  : string;
   fld_names : list of string;
};

// Instead of using the (probably) problematic "each" statment
// I "register" each reg_file
extend vr_ad_manager {
   reg_file_cov_list : list of vr_ad_reg_file;
};
extend vr_ad_reg_file {
    post_generate() is also {
        vr_ad_manager.reg_file_cov_list.add(me);
    };
};


/// To be removed, not used anymore - using reflection
--======================================================================
-- Coverage API: Extract the names of all covered fields
--======================================================================
struct ad_cover_struct like user_cover_struct {
   registers : list (key:reg_name) of vr_ad_reg_cov;
   start_item() is {
      var cur_reg : vr_ad_reg_cov;
      var reg_kind : string;
   
       

       if item_name not in {"kind";"direction"} {
                    
           if instance_name ~ "/kind==(\w*)/" {
               reg_kind = $1;
           };
           
           if registers.key_exists(reg_kind) {
               cur_reg = registers.key(reg_kind);
           } else {
               cur_reg = new vr_ad_reg_cov with {
                   .reg_name = reg_kind;
               }; 
               registers.add(cur_reg); 
           };
           cur_reg.fld_names.add(item_name);
       };
       
       out("\n");
   }; 
};

extend global {

    rf_vr_ad_reg_file : rf_struct;
    init() is also {
        rf_vr_ad_reg_file = rf_manager.get_type_by_name("vr_ad_reg_file").as_a(rf_struct);
    };

    --======================================================================
    --  Create coverage definitions for all register files in the VE
    --====================================================================== 
    vr_ad_create_reg_files_cov(file_name : string) is {
       
        // Get all register file in the environment
        var all_files   : list of vr_ad_reg_file =  vr_ad_manager.reg_file_cov_list;
        var file_line   : string;
        var file_lines  : list of string;
        open_file(file_name, TRUE);
        
        out("Extracting coverage information...");
          
        file_lines.add(vr_ad_set_files_unique_name_code());
     
        for each (reg_file) in all_files {
            var reg_file_inst_name : string =  vr_ad_get_reg_file_field_name(reg_file);
            if reg_file_inst_name == "" {
                reg_file_inst_name = append(reg_file.kind,"_",dec(index));
            } else {
                reg_file_inst_name = 
                  str_replace(reg_file_inst_name,".","__");
            };
            out("     Creating coverage definitions for: ",reg_file,"...");
            file_lines.add( vr_ad_create_reg_file_cov_code(reg_file, reg_file_inst_name));
        }; 
        
        // Output
        var f : file =  files.open(file_name, "rw", "text file");

        for each (l) in file_lines {
            files.write(f,l);
            -- out(l);
        }; 
        files.close(f);   
        
        close_file(file_name); 
    };
    
    
    --======================================================================
   -- Get register file field name
   --======================================================================
   vr_ad_get_reg_file_field_name(rfile : vr_ad_reg_file) : string is {
       var parent_unit := rfile.get_unit();
       var rf_parent_unit := rf_manager.get_exact_subtype_of_instance(parent_unit); 
       var all_son_fields : list of string;
       var ctr := 0;
       var found : bool = FALSE;
        
       for each in rf_parent_unit.get_fields() {
           if it.get_type().get_base_list_elem_type() is a rf_struct (rfs) and
             rfs.get_when_base() == rf_vr_ad_reg_file  {
               if it.get_type() is not a rf_list {
                   // field is of a vr_ad_reg_file
                   if rfile == it.get_value(parent_unit).get_value().unsafe() {
                       // this field is the field we are looking for
                       result = append(parent_unit.e_path(), "__", it.get_name());
                       found = TRUE;
                   };
                   ctr += 1;
               } else {
                   // field is a list of vr_ad_reg_file
                   var the_list: rf_value_holder = it.get_value(parent_unit);
                   var list_size: int = rf_manager.get_list_size(the_list);
                   for i from 0 to list_size-1 {
                       // getting the one in the list   
                       if rfile == rf_manager.get_list_element(the_list, i).get_value().unsafe() {
                           result = dec(parent_unit.e_path(), "__", it.get_name(), "__", i);
                           found = TRUE;
                       };
                       ctr += 1;
                   };
                   if found {
                       break;
                   };
               };
           };
       };
       result = str_replace(result,"[","__");
       result = str_replace(result,"]","__");
       
       // the old code, does not handle well lists of vr_ad_reg_file (efrat)
       //   var rf_flds : list of rf_field =
       //  rf_manager.get_exact_subtype_of_instance(parent_unit).get_fields().all(
       //  it.get_type().get_name() ~ "/vr_ad_reg_file$/");
       // var fld_idx := 
       //   rf_flds.first_index(rfile==it.get_value(parent_unit).get_value().unsafe());
       //  if  fld_idx != UNDEF {
       //    result = append(parent_unit.e_path(),".",rf_flds[fld_idx].get_name());
       //    result = str_replace(result,"[","__");
       //    result = str_replace(result,"]","__");
       // };
       
   };
   
   --======================================================================
   -- Gets a register instance and returns a list of its fields that contain
   -- coverage definitions
   --====================================================================== 
   vr_ad_get_reg_cov_fields(reg : vr_ad_reg) : list of vr_ad_reg_cov_field is {
       // Get field defs
      
       var s : rf_struct = rf_manager.get_exact_subtype_of_instance(reg);
       var reg_kind    : string = str_lower(append(reg.kind));
       var fld_name    : string;
       var fld_type    : string;
       var ignore_text : string;
       var fld_size    : uint;
       var rf_fld      : rf_field;
       
       var all_fields := s.get_fields();
          
       for each (g) in s.get_cover_groups() {
           if g.get_name() == "reg_access"  {
               for each (i) in g.get_relevant_items(s) {
                   if i.get_name() == "kind" or
                     i.get_name() == "direction" or 
                     i.get_name() == "cross__kind__direction" or
                     i.is_no_collect() {
                       continue;
                   };
                   if i is a rf_simple_cover_item (si) {
                       // cover item is of a field, as requested by user
                       fld_name = str_replace(i.get_name(), append(reg_kind, "_"), "");
                       ///fld_type = si.get_type().get_name();
                       ignore_text = "";
                   };
                   if i.get_name() ~ append("cross__", reg_kind, "*", "__direction") {
                       // cover item is of a cross, added by vr_ad, because field defined as cov_r or cov_w
                       fld_name = str_replace(i.get_name(), append(reg_kind, "_"), "");
                       fld_name = str_replace(fld_name, "cross__", "");
                       fld_name = str_replace(fld_name, "__direction", "");
                       
                       if i.get_text() ~ "READ only" {
                           ignore_text = ", ignore = direction == WRITE";
                       }; 
                       if i.get_text() ~ "WRITE only" {
                           ignore_text = ", ignore = direction == READ";
                       };
                      
                      
                   };
                   rf_fld = all_fields.first(it.get_name() == fld_name);
                   fld_type = "";
                   fld_size = 2; // default, small size - no buckets
                   if rf_fld != NULL {
                       fld_type = rf_fld.get_type().get_name();
                       if rf_fld.get_type() is a rf_enum (e) {
                           fld_size = e.get_items().size();
                       };
                   };
                   var cov_field := new vr_ad_reg_cov_field with {
                       .name = fld_name;
                       .type = fld_type;
                       .size = fld_size;
                       .ignore = ignore_text;
                   };
                   result.add(cov_field);             
               };
           };
       };
       
      message(HIGH,reg," cov fields: ",result);
      
   };
   
    // To be removed, this method is not used
    --======================================================================
    --  Create coverage definitions for a register file instance
    --====================================================================== 
    vr_ad_create_reg_file_cov(reg_file : vr_ad_reg_file, 
                              inst_name : string, file_name : string) : list of string is {
        out("Extracting coverage information...");
        var cover_info: ad_cover_struct = new;
        compute cover_info.scan_cover("vr_ad_reg");
        
        var file_lines : list of string = vr_ad_create_reg_file_cov_code(reg_file, inst_name);
        // Output
        var f : file;
        open_file(file_name, TRUE);

        f =  files.open(file_name,"rw","text file");
        for each (l) in file_lines {
            files.write(f,l);
            //  out(l);
        }; 
        files.close(f);
        
        close_file(file_name);
    };

   --======================================================================
   --  Create coverage definitions for a cover group
   --====================================================================== 
    vr_ad_extend_cover_group(reg_file : vr_ad_reg_file) : list of string is {
        var multiple_inst_of_type : bool;
        var reg_index       : string;
        // For multiple instances of the same register kind
        var processed_regs : list (key:name) of vr_ad_processed_regs;

        // go over all registers
        for each (node) using index (node_idx) in reg_file.ad_nodes {
            // Limitation - register file in register file is not supported
            if node.ad_item is a vr_ad_reg (cur_reg) {
                
                var reg_kind_l := str_lower(cur_reg.kind.as_a(string));
                if processed_regs.key_exists(reg_kind_l) {
                    multiple_inst_of_type = TRUE;
                    processed_regs.key(reg_kind_l).idx += 1;
                } else {
                    var proc_kinds := new vr_ad_processed_regs with {
                        .name = reg_kind_l;
                    };
                    processed_regs.add(proc_kinds);
                    // Check whether the register kind is unique
                    var same_kind_regs : list of vr_ad_reg =  reg_file.get_regs_by_kind(cur_reg.kind);
                    multiple_inst_of_type = same_kind_regs.size() > 1;
                };
                
                // Get the covered fields 
                var register_fields : list of vr_ad_reg_cov_field =  vr_ad_get_reg_cov_fields(cur_reg);
                
                
                
                // Calc register index
                reg_index = multiple_inst_of_type ? append("__",processed_regs.key(reg_kind_l).idx) : "";
               
                var fld_name        : string;
                var max_int_buckets : uint = ilog2(get_config(cover, max_int_buckets));
                
                for each (fld) in register_fields {
                    fld_name = fld.name;
                    if fld.name ~ append("/",reg_kind_l,"_(\w*)/") {
                        fld_name = $1;
                    };                
                
                    result.add( 
                        append("        item ",reg_kind_l,reg_index,"__",fld_name,
                               " : ",fld.type, " = \n         cur_reg.as_a(",
                               cur_reg.kind, " vr_ad_reg).", fld_name,"\n",
                               "            using when = ad_nodes[",node_idx,
                               "].ad_item == cur_reg, no_collect"
                              ));
                    
                    if (fld.size > max_int_buckets) {
                        result.add(append(", ranges = {",
                                          " range ([0],\"Min [0]\");",
                                          " range ([1..", ipow(2,fld.size)-2,"],\"In Between [1..",
                                          ipow(2,fld.size)-2,"]\");",
                                          " range ([",ipow(2,fld.size)-1,"],\"Max [",
                                          ipow(2,fld.size)-1,"]\");",
                                          " }"));               
                    };     
                    result.add(";");
                    
                    result.add(append("        cross direction, ",
                                      reg_kind_l,reg_index,"__",fld_name," using name = ",
                                      reg_kind_l,reg_index,"____",fld_name,
                                      fld.ignore,";"));
                };
            };
       };
    };
    
    
   --======================================================================
   --  Create coverage definitions for a register file instance
   --====================================================================== 
    vr_ad_create_reg_file_cov_code(reg_file : vr_ad_reg_file, 
                                   inst_name : string) : list of string is {
        
        result.add(append("extend vr_ad_reg_file_inst_name : [",
                          inst_name,"];"));
        result.add(append("extend ",inst_name," vr_ad_reg_file {"));
        
        
        var cov_def := vr_ad_extend_cover_group(reg_file);
        
       
        result.add(append("    cover reg_access (inst_name == ",
                          inst_name,") using also text= \"", str_replace(inst_name,"__","."),"\" is also {"));
        result.add(cov_def);
        result.add("    };");

        result.add(append("    cover reg_updated_cover (inst_name == ",
                          inst_name,") using also text= \"", str_replace(inst_name,"__","."),"\" is also {"));
        
        result.add(cov_def);
        result.add("    };");

#ifdef VR_AD_USER_TIMED_COVER {   
        result.add(append("    cover user_defined_reg_cover (inst_name == ",
                          inst_name,") using also text= \"", str_replace(inst_name,"__","."),"\" is also {"));
        
        result.add(cov_def);
        result.add("    };");
};
        
        result.add("};"); 
   };
    
  
                    
   --======================================================================
   -- Automatically assign unique names for all register files, to enable
   -- coverage per instance
   --====================================================================== 
   vr_ad_set_files_unique_name_code() : list of string is {
      result.add(<<#:
       --======================================================================
       -- Coverage definitions;
       --======================================================================
       // Update the register file on each register access
       extend vr_ad_reg {
         on reg_access {
            for each (parent) in get_parents() {
               if parent is a vr_ad_reg_file (rf) {
                              rf.cur_reg = me;
                  emit rf.reg_access;
               };
            };
         };
         on reg_updated {
            for each (parent) in get_parents() {
               if parent is a vr_ad_reg_file (rf) {
                              rf.cur_reg = me;
                  emit rf.reg_updated;
               };
            };
         };
           
           
#ifdef VR_AD_USER_TIMED_COVER {   
         on user_defined_reg_cover {
            for each (parent) in get_parents() {
               if parent is a vr_ad_reg_file (rf) {
                              rf.cur_reg = me;
                  emit rf.user_defined_reg_cover;
               };
            };
         };
};           
      };
      
      type vr_ad_reg_file_inst_name : [NONE];
      extend vr_ad_reg_file {
         !inst_name   : vr_ad_reg_file_inst_name;
         !cur_reg : vr_ad_reg;
         event reg_access;
         event reg_updated;
         event reg_updated_cover;
         event user_defined_reg_cover;

          on reg_updated {
              emit reg_updated_cover;
          };
          
          cover reg_access is {
            item inst_name using per_instance, ignore = inst_name == NONE;
            item direction : vr_ad_rw_t = cur_reg.static_info.direction;
         };
          cover reg_updated_cover is {
            item inst_name using per_instance, ignore = inst_name == NONE;
            item direction : vr_ad_rw_t = cur_reg.static_info.direction;
         };
#ifdef VR_AD_USER_TIMED_COVER {   
       cover user_defined_reg_cover is {
        item direction : vr_ad_rw_t = cur_reg.static_info.direction;
       };
};          
      };
      
      extend vr_ad_manager {
         reg_file_cov_idx : uint;
         get_name() : vr_ad_reg_file_inst_name is {
            
            var reg_file_cov_inst_names := all_values(vr_ad_reg_file_inst_name);
            reg_file_cov_idx += 1;
            if reg_file_cov_inst_names.size() > reg_file_cov_idx {
               return reg_file_cov_inst_names[reg_file_cov_idx];
            };
         };
      };
      
      extend vr_ad_reg_file {
         post_generate() is also {
            inst_name = vr_ad_manager.get_name();
         };
      };

      // Turn off register per_instance definition
      extend vr_ad_reg {
#ifndef VR_AD_NO_COVER {    
#ifndef VR_AD_NO_AUTO_COVER {    
         cover reg_access is also {
            item kind using also per_instance = FALSE;
         };
         cover reg_updated_cover is also {
            item kind using also per_instance = FALSE;
         };
};
};
#ifdef VR_AD_USER_TIMED_COVER {   
          cover user_defined_reg_cover is also {
              item kind using also per_instance = FALSE;
         };
};
      };
      end #);
   };
                    
    open_file(file_name : string, new_file : bool) is {
        var f : file;
        if new_file then {
            f =  files.open(file_name, "w", "text file");
        } else {
            f =  files.open(file_name, "rw", "text file");
        };
        files.write(f,"<'");
        files.close(f);
    }; 
    close_file(file_name : string) is {
        var f :=  files.open(file_name, "rw", "text file");
        files.write(f,"'>");
        files.close(f);
    };
                          
   
};

'>
