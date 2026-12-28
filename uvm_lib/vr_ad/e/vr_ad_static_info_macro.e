## UVC MSI mode checksum: 1300443413
------------------------------------------
Macros handling access of fields in static_info, in case we are in
VR_AD_ON_DEMAND_STATIC_INFO and static_info does not exist

static_info.reset_value -> me.reset_value (etc.)
static_info.<general_access> -> get_static_info().<general_access>
set_static_info() is {...;something about reset_value...} -> 

set_static_info() is [also] {...;something about reset_value...}
+
update_static_info() is [also] {something about reset_value}

------------------------------------------

<'
package vr_ad;

#ifdef VR_AD_ON_DEMAND_STATIC_INFO {

// The following set of macros enables access to the static info even when in VR_AD_ON_DEMAND_STATIC_INFO mode.
// Some of it create the static and some translate the code the new version (for backward compatibility)
    

define <vr_ad_dynamic_static_info_field_access'exp> "[<PREFIX>[<prefix'exp>][ ].][ ]static_info.<name>" as computed {
    if <name> == "reset_value"
      or <name> == "p_ad"
      or <name> == "abs_addr"
      or <name> == "indirect_info" {
        result = append(<PREFIX>, <name>);
    } else {
        result = append(<PREFIX>, "get_static_info().", <name>);
    };
};

define <vr_ad_dynamic_static_info_method_call'exp> "[<PREFIX>[<prefix'exp>][ ].][ ]static_info.(<CALL><name>\(<exp>,...\))" as {
    <PREFIX>get_static_info().<CALL>
};

extend global {
    vr_ad_do_nothing() is empty;
};

//this macro handles extensions of "set_static_info" which also update the reset_value
//since set_static_info is not called if static_info is kept NULL
define <vr_ad_reset_value_set_static_info'struct_member> "set_static_info\(\) is[ first| only| also] {<line'action>;...}" as computed {
    //this is to prevent recursion - once we remove reset_value from the 
    //static info we can avoid this cludge
    if <line'actions>[0] ~ "/vr_ad_do_nothing/" {
        reject_match();
    };
    
    var reset_value_lines:list of string;
    for each in <line'actions> {
        var str := str_expand_dots(it);
        if str ~ "/reset_value/" {
            reset_value_lines.add(str_replace(str,"static_info.reset_value","reset_value"));
        };
    };
    
    if reset_value_lines is empty {
        reject_match();
    };
    
    var los:list of string;
    var is_str := <2>==""?"":append(<2>," ");
    
    los.add(append("set_static_info() is ",is_str,"{"));
    los.add(       "vr_ad_do_nothing();");
    los.add(       str_join(<line'actions>,";"));
    los.add(       "};");
    
    los.add(append("update_reset_value() is ",is_str,"{"));
    los.add(       str_join(reset_value_lines,";"));
    los.add(       "}");
    
    result = str_join(los,"");
    
};

};--#ifdef
'>
