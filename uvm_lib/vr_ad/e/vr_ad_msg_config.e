## UVC MSI mode checksum: 4004600940
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_msg_config.e

Title       : Register package - messages handling

Created     : 2012

Description : Configuration of messages

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2011 Cadence Design Systems, Inc.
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

#ifdef SPECMAN_VERSION_10_20_OR_LATER {
extend vr_ad_reg_base {
    tr_get_attribute_value(inst: any_struct, 
                           name: string): string is {
        case name {
            "address" : {
                result = "";
                if static_info != NULL {
                    var m : vr_ad_group;
                    var ctr : uint = 0;
                    
                    m = static_info.access_path;
                    while result == "" and ctr < 10 and m != NULL {
                        if m is a vr_ad_map then {
                            result = append(get_abs_addr(m.as_a(vr_ad_map)));
                        } else {
                            m = m.access_path;
                        };
                    };
                    
                };
            };
            "data" : {
                #ifndef SPECMAN_VERSION_14_20_OR_LATER {
                    if static_info != NULL {
                        result = append(static_info.cur_value);
                    } else {
                        result = append(read_reg_rawval());
                    };
                };
            };
        };
    };
    
    #ifdef SPECMAN_VERSION_14_20_OR_LATER {
        data(): vr_ad_addr_t is {
            if static_info != NULL {
                result = static_info.cur_value;
            } else {
                result = read_reg_rawval();
            };
        };
    };
};

extend vr_ad_operation {
    tr_get_attribute_value(inst: any_struct,
                           name: string): string is {
        
        if name == "data" {
            result = (direction == WRITE or ended ? append(me.get_data())
                      : "?");
        };
    };
};

extend vr_ad_sequence_driver {
    // Configure the transaction recording
    connect_pointers() is also {
        var tr_cfg :=  get_recording_config();
        
        // vr_ad_operation attributes
        tr_cfg.register_field_attribute("vr_ad_operation", "address");
        tr_cfg.register_callback_attribute("vr_ad_operation", "data");
        
        // vr_ad_reg attributes
        #ifdef SPECMAN_VERSION_14_20_OR_LATER {
            tr_cfg.register_method_attribute("vr_ad_reg_base", "data");
        }
        #else {
            tr_cfg.register_callback_attribute("vr_ad_reg_base", "data");
        };
        tr_cfg.register_callback_attribute("vr_ad_reg_base", "address");

        assign_recording_config(tr_cfg);
    };
};


extend vr_ad_reg_file {
    // Configure the transaction recording
    run() is also {
        var tr_cfg := get_unit().get_recording_config();
        
         
        // vr_ad_reg attributes
        tr_cfg.register_callback_attribute("vr_ad_reg_base", "address");
        #ifdef SPECMAN_VERSION_14_20_OR_LATER {
            tr_cfg.register_method_attribute("vr_ad_reg_base", "data");
        }
        #else {
            tr_cfg.register_callback_attribute("vr_ad_reg_base", "data");
        };

        tr_cfg.set_attribute_sampling("vr_ad_reg_base",  "address",
                                      {STARTED; ENDED});
        tr_cfg.set_attribute_sampling("vr_ad_reg_base",  "data",
                                      {STARTED; ENDED});

        get_unit().assign_recording_config(tr_cfg);
    };    
};
}; // ifdef SPECMAN_VERSION_10_20 

#ifdef SPECMAN_VERSION_11_10_OR_LATER {
extend vr_ad_reg_file {
    run() is also {
        var tr_cfg := get_unit().get_recording_config();
        tr_cfg.set_attribute_sampling("vr_ad_reg_base",  "address",
                                      {STARTED; INFO; ENDED});
        tr_cfg.set_attribute_sampling("vr_ad_reg_base",  "data",
                                      {STARTED; INFO; ENDED});
        get_unit().assign_recording_config(tr_cfg);
    };
};
}; // SPECMAN_VERSION_11_10_OR_LATER 
'>


Backward compatability MODE - perform message() with no tags

<'
extend global {
    uvm_vr_ad_new_msg : bool;
    
    uvm_vr_ad_use_sdm_msg(use_it : bool = TRUE) is {
        uvm_vr_ad_new_msg = use_it;
    };
};

define <vr_ad_message'action> "vr_ad_message[ ]\(<any>\)" as {
    if (not global.uvm_vr_ad_new_msg) {
        message(<any>);
    };
};

extend global {
    _uvm_vr_ad_reported_old : bool;
    vr_ad_old_message() : bool is {
        result = TRUE;
        if (global.uvm_vr_ad_new_msg) {
            result = FALSE;
        };
#ifndef VR_AD_NO_DEPR_OLD_MESSAGE {   
#ifdef SPECMAN_VERSION_14_10_OR_LATER {
        if result == TRUE and not _uvm_vr_ad_reported_old {
             sn_notify(DEPR_UVM_VR_AD_OLD_MESSAGE, NULL);

            _uvm_vr_ad_reported_old = TRUE;
        };
};
};
    };
};

'>


msg_info:

  Supported in 11.1 and later
  Older versions - use message()

<'
define <vr_ad_msg_info_u'action> "vr_ad_msg_info[ ]\(<any>\)" as {
    vr_ad_msg_info_i <any>;
};


// Specman prior 11.1 do not have msg_info. Use message().
//
#ifndef SPECMAN_VERSION_11_10_OR_LATER {
define <vr_ad_info1_old'action> "vr_ad_msg_info_i (<VERB_ID>FULL|HIGH|MEDIUM|LOW|NONE)[ ],[ ]<short_msg'string>[ ],[ ]<msg_item1'exp>[ ],<msg_body'string>[ ]" as computed {
    result = appendf("message(VR_AD_MSG, %s,%s)", <VERB_ID>, <msg_body'string>);
};  
define <vr_ad_info2_old'action> "vr_ad_msg_info_i (<VERB_ID>FULL|HIGH|MEDIUM|LOW|NONE)[ ],[ ]<short_msg'string>[ ],[ ]<msg_item1'exp>[ ],[ ]<msg_item2'exp>,[ ]<msg_body'string>[ ]" as computed {
    result = appendf("message(VR_AD_MSG, %s,%s)", <VERB_ID>, <msg_body'string>);
};  
};



// Specman 11.1 and above - call msg_info()
//
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
    
    // one-item messages
    define <vr_ad_info1_new'action> "vr_ad_msg_info_i (<VERB_ID>FULL|HIGH|MEDIUM|LOW|NONE)[ ],[ ]<short_msg'string>[ ],[ ]<msg_item1'exp>[ ],<msg_body'string>[ ]" as computed {
    result = appendf("msg_info(VR_AD_MSG, %s, %s, %s) {it.body_text = %s};",<VERB_ID>,<short_msg'string>,<msg_item1'exp>.to_string(),<msg_body'string>);
};  

   // two-items messages
   define <vr_ad_info2_new'action> "vr_ad_msg_info_i (<VERB_ID>FULL|HIGH|MEDIUM|LOW|NONE)[ ],[ ]<short_msg'string>[ ],[ ]<msg_item1'exp>[ ],[ ]<msg_item2'exp>,[ ]<msg_body'string>[ ]" as computed {
    result = appendf("msg_info(VR_AD_MSG, %s, %s, %s, %s){it.body_text = %s };",<VERB_ID>,<short_msg'string>,<msg_item1'exp>.to_string(),<msg_item2'exp>.to_string(),<msg_body'string>);
};  
};



// 12.1 behaviour: A logger, in sys, dedicated to vr_ad messages
extend sys {
    vr_ad_logger : message_logger is instance;
     
   keep vr_ad_logger.tags == {VR_AD_MSG};
   
    // At first stage, the logger does not handle any messages.
    keep soft vr_ad_logger.verbosity == NONE;
};

#ifdef SPECMAN_VERSION_12_20_OR_LATER {
// if trace is called before generation is finished - 
// should keep the request here, and activate after generation
extend global {
    trace_req    : bool;
    on_off       : bool;
    verb         : message_verbosity;
    trans_screen : bool;
    change_v     : bool;
    
    uvm_vr_ad_set_trace(i_on_off       : bool, 
                        i_verb         : message_verbosity,
                        i_trans_screen : bool,
                        i_change_v     : bool) is {
        global.uvm_vr_ad_new_msg = TRUE;
        trace_req = TRUE;
        on_off = i_on_off;
        verb = i_verb;
        trans_screen = i_trans_screen;
        change_v = i_change_v;
        sys.uvm_vr_ad_set_trace_mode();
    };
};
extend sys {
    post_generate() is also {
        uvm_vr_ad_set_trace_mode();
    };
    
    uvm_vr_ad_set_trace_mode() is {
        if global.trace_req {
            if change_v {
                if global.trans_screen {
                    message_manager.set_transaction_messages(sys, VR_AD_MSG, global.verb);
                } else {
                    message_manager.set_screen_messages(sys, VR_AD_MSG, global.verb);
                };
            } else {
                if global.trans_screen {
                    // transaction
                    if global.on_off {
                        message_manager.set_transaction_messages(sys, VR_AD_MSG, HIGH);
                    } else {
                        message_manager.set_transaction_messages_off(sys, VR_AD_MSG);
                    };
                } else {
                    // screen
                    if global.on_off {
                        message_manager.set_screen_messages(sys, VR_AD_MSG, HIGH);
                   } else {
                        message_manager.set_screen_messages_off(sys, VR_AD_MSG);
                    };
                };
            };
        };
    };
};

define <uvm_vr_ad_trace1'command> "trace vr_ad trans on" as {
    global.uvm_vr_ad_set_trace(TRUE, NONE, TRUE, FALSE);
};
define <uvm_vr_ad_trace2'command> "trace vr_ad trans off" as {
    global.uvm_vr_ad_set_trace(FALSE, NONE, TRUE, FALSE);
};
define <uvm_vr_ad_trace3'command> "trace vr_ad on" as {
    global.uvm_vr_ad_set_trace(TRUE, NONE, FALSE, FALSE);
};
define <uvm_vr_ad_trace4'command> "trace vr_ad off" as {
    global.uvm_vr_ad_set_trace(FALSE, NONE, FALSE, FALSE);
};

define <uvm_vr_ad_trace_msg5'command> "trace vr_ad FULL" as {
    global.uvm_vr_ad_set_trace(TRUE, FULL, FALSE, TRUE);
};
define <uvm_vr_ad_trace_msg6'command> "trace vr_ad[ HIGH]" as {
    global.uvm_vr_ad_set_trace(TRUE, HIGH, FALSE, TRUE);
};
define <uvm_vr_ad_trace_msg7'command> "trace vr_ad MEDIUM" as {
    global.uvm_vr_ad_set_trace(TRUE, MEDIUM, FALSE, TRUE);
};
define <uvm_vr_ad_trace_msg8'command> "trace vr_ad LOW" as {
    global.uvm_vr_ad_set_trace(TRUE, LOW, FALSE, TRUE);
};
define <uvm_vr_ad_trace_msg9'command> "trace vr_ad NONE" as {
    global.uvm_vr_ad_set_trace(TRUE, NONE, FALSE, TRUE);
};


define <uvm_vr_ad_trace_msg10'command> "trace vr_ad trans FULL" as {
    global.uvm_vr_ad_set_trace(TRUE, FULL, TRUE, TRUE);
};
define <uvm_vr_ad_trace_msg11'command> "trace vr_ad trans[ HIGH]" as {
    global.uvm_vr_ad_set_trace(TRUE, HIGH, TRUE, TRUE);
};
define <uvm_vr_ad_trace_msg12'command> "trace vr_ad trans MEDIUM" as {
    global.uvm_vr_ad_set_trace(TRUE, MEDIUM, TRUE, TRUE);
};
define <uvm_vr_ad_trace_msg13'command> "trace vr_ad trans LOW" as {
    global.uvm_vr_ad_set_trace(TRUE, LOW, TRUE, TRUE);
};
define <uvm_vr_ad_trace_msg14'command> "trace vr_ad trans[ NONE|off]" as {
    global.uvm_vr_ad_set_trace(TRUE, NONE, TRUE, TRUE);
};

};



define <uvm_vr_ad_remove'command> "vr_ad (<STATUS>remove|add) (<DIR>write|Write|read|Read|compare|Compare) messages" as computed {
 
    global.vr_ad_manager.control_messages(<STATUS>, <DIR>);
};



'>
