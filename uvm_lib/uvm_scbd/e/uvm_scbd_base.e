## UVC MSI mode checksum: 4187308078
// ----------------------------------------------------------------------------
// File name   :  uvm_scbd_base.e
// 
// Title       :  Base components of scbd
// 
// Project     :  uvm scbd
// 
// Developers  :  Cadence UVM team
// 
// Description :  Declerations of base units / structs of scbd
// 
// Notes       :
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
//----------------------------------------------------------------------
// ----------------------------------------------------------------------------
<'
package uvm_scbd;

extend message_tag: [UVM_SCBD];

extend objection_kind     : [uvm_scbd_empty];

// Status of item in the scoreboard
type uvm_scbd_status_t    : [PENDING,   // Waiting for a match
                             UNCERTAIN, // Might be matched, and might not
                                        // both behaviors expected
                             MATCHED,   // a match was found
                             DROPPED];  // Not expected to be matched
type uvm_scbd_port_kind_t : [GENERIC];
type uvm_scbd_err_kind_t  : [UVM_SCBD_ERR_UNKNOWN_ITEM,
                             UVM_SCBD_ERR_MISMATCH,
                             UVM_SCBD_ERR_ITEM_DROPPED,
                             UVM_SCBD_ERR_WRONG_PORT,
                             UVM_SCBD_ERR_WRONG_STREAM_ID,
                             UVM_SCBD_ERR_DUPLICATE_MATCH,
                             UVM_SCBD_ERR_ITEM_MISPLACED,
                             UVM_SCBD_ERR_NOT_EMPTY,
                             UVM_SCBD_ERR_TIMEOUT,
                             UVM_SCBD_ERR_ITEM_NOT_FOUND
];

define UNCERTAIN_MAX_COUNT 1000;


// these methods enable the pre run detection phase of the scoreboard.
// they are not called during the run
extend sys {
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_add_pw_from_ap_u(ap: any_port): port_wrapper_s is {
        var my_scbd: uvm_scoreboard = ap.try_enclosing_unit(uvm_scoreboard);
        if my_scbd == NULL { // not a scoreboard connection
            return NULL;
        };
        return my_scbd.get_add_pw(ap);
    };

    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_match_pw_from_ap_u(ap: any_port): port_wrapper_s is {
        var my_scbd: uvm_scoreboard = ap.try_enclosing_unit(uvm_scoreboard);
        if my_scbd == NULL { // not a scoreboard connection
            return NULL;
        };
        return my_scbd.get_match_pw(ap);
    };
};

struct uvm_scbd_item {
    !scbd_status       : uvm_scbd_status_t; 
    add_port_name      : string;
    match_port_name    : string;
    stream_id          : uint;
    timestamp          : time;
    associated_struct  : any_struct;
    originator         : any_struct;
    match_port         : any_port;
    key                : uint;
    scbd_virtual_item  : uvm_scbd_virtual_item;
    
    keep soft stream_id == UNDEF-1;
    get_originator_string(): string is {
    	if originator != NULL {
    		return originator.to_string();
    	} else {
    		return "NULL";
    	};
    };
};

struct uvm_scbd_match_item like uvm_scbd_item {
    add_item : uvm_scbd_add_item; 
};

struct uvm_scbd_add_item like uvm_scbd_item {
    add_port              : any_port;
    match_item            : uvm_scbd_match_item;
    stream_ooo_depth      : uint;
    match_port_ooo_depth  : uint;
    add_port_ooo_depth    : uint;
    global_ooo_depth      : uint;
    duplicate_item        : bool;
}; 

struct uvm_scbd_virtual_item {
    !scbd_all_items  : list of uvm_scbd_add_item;
};

struct uvm_scbd_item_handler_s {
    !scoreboard  : uvm_scoreboard;
    !port        : any_port;
    kind         : uvm_scbd_port_kind_t;
    name         : string;
    
    handle_item(originator: any_struct) is empty;
};

struct port_wrapper_s {
    scbd                        : uvm_scoreboard; 
    package !port_set_organizer : port_set_organizer_s;
    port_name                   : string;
    item_handler                : uvm_scbd_item_handler_s;
    set_port_name(name: string) is {
        port_name = name;
    };
    get_port_name():string is {
        return port_name;
    };

    scbd_reset() is empty;
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    package detect_topology() is {
        if port_set_organizer == NULL then {
            var i: uint;
            var add_bound_ports: list of port_wrapper_s;
            var match_bound_ports: list of port_wrapper_s;
            var out_port: any_port;
            var port_list: list of any_port;
            port_list = analysis_port.get_bound_set();
            if port_list.size() == 0 then {
                scbd.dont_use_pso = TRUE;
                if str_empty(port_name) then {
                    port_name = str_split(analysis_port.e_path(),".").top();
                };
                return;
            };
            for each in port_list do {
                i += 1;
                var add_pw: port_wrapper_s = sys.get_add_pw_from_ap_u(it);
                var match_pw: port_wrapper_s = sys.get_match_pw_from_ap_u(it);
                out_port = it.direction() == out ? it : out_port; 
                if add_pw!=NULL {
                    add_bound_ports.add(add_pw);
                } else if match_pw!=NULL {
                    if match_pw.scbd is a uvm_scoreboard then {
                        match_bound_ports.add(match_pw);
                    };
                };
                if str_empty(port_name) then {
                    port_name = str_split(it.e_path(),".").top();
                };
            };
            if i == 0 then {
                warning(scbd," has some unbound ports!!!");
            };
            port_set_organizer = new;
            for each in add_bound_ports {
                .port_set_organizer = port_set_organizer;
            };
            for each in match_bound_ports {
                .port_set_organizer = port_set_organizer;
            };
            port_set_organizer.add_port_wrappers = add_bound_ports;
            port_set_organizer.match_port_wrappers = match_bound_ports;
            port_set_organizer.out_port = out_port;
            port_set_organizer.port_count = add_bound_ports.size() + 
                                            match_bound_ports.size();
            port_set_organizer.prepare();
        };
    };

    !analysis_port: any_port;
    
    handle_transaction(s: any_struct) is {        
    message(UVM_SCBD, HIGH, me, " processing ",s);
        port_set_organizer.process_monitored_transaction(s);
    };


    run() is also {
        detect_topology();
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //Called when an item is written to an add port.
    //////////////////////////////////////////////////////////////////////////
    generic_add_item(scbd_virtual_item: uvm_scbd_virtual_item,
                     originator: any_struct) is {
        scbd_msg(UVM_SCBD, LOW, "add process started for ", originator);
        scbd.current_virtual_item = scbd_virtual_item;
        scbd.set_current_port(analysis_port);
        scbd.set_current_originator(originator);
        add_item(originator);
        msg_started(UVM_SCBD,MEDIUM, "Pending item", originator);
        
        // check if there are items waiting in the delay-matches list
        // [ES] i removed the "if". why not always look in the cached_matches list?
        //if scbd.delay_match_period > 0 then {
            scbd.delay_match_in_scbd(NULL);
        //};
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //Called by generic_add_item, when an item is written to the add port
    //////////////////////////////////////////////////////////////////////////
    add_item(originator:any_struct) is {
        if item_handler != NULL {
            item_handler.handle_item(originator);
        } else {
            scbd.generic_add(analysis_port,originator);
        };
    };

    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    generic_match_item(source       : uvm_scbd_virtual_item,
                       originator   : any_struct,
                       report_error : bool): uvm_scbd_virtual_item is {
       
        if scbd.delay_match_period > 0 then {
            result = source;
            start delayed_generic_match(source,originator,report_error);
        } else {
            scbd.set_current_originator(originator);
            scbd.set_current_port(analysis_port);
            scbd.report_error = report_error;
            scbd.current_virtual_item = source;
            result = match_item(originator);
        };
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    delayed_generic_match(source:uvm_scbd_virtual_item,
                          originator: any_struct,
                          report_error: bool) @scbd.scbd_event is {
        if scbd.delay_match_period > 1 then {
            sync [scbd.delay_match_period-1] ;
        };
        scbd.set_current_originator(originator);
        scbd.set_current_port(analysis_port);
        scbd.report_error = report_error;
        scbd.current_virtual_item = source;
        compute(match_item(originator));
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    match_item(originator:any_struct):uvm_scbd_virtual_item is {
        result = scbd.generic_match(analysis_port,originator);
    };
};



unit uvm_scoreboard {

    short_name() : string is only {
        return append(name);
    };
    short_name_style() : vt_style is only {
        return DARK_GREEN;
    };
    
    // Note: Since Specman 12.2 no need for loggers.
    // Here for compatability, will be removed in the future
    logger : message_logger is instance;
      keep soft logger.modules == "*";
      //keep soft logger.tags == {UVM_SCBD};
      keep logger.to_screen;
      keep soft logger.verbosity == MEDIUM;
    
    name : string;
      keep soft name == me.e_path();
    
    error_tolerant : bool; 
      keep soft not error_tolerant;
    
    !add_port_wrappers    : list of port_wrapper_s;
    !match_port_wrappers  : list of port_wrapper_s;
    !item_handlers        : list of uvm_scbd_item_handler_s;
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    set_current_originator(originator: any_struct) is {
        current_originator = originator;
    };

    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    set_current_port(port: any_port) is {
        current_port = port;
    };
    
    // set_port_name()
    // api, might be called by the user for setting a logical name to the port
    set_port_name(named_port: any_port,name: string) is {
        var pw: port_wrapper_s;
        pw = get_add_pw(named_port);
        if pw == NULL then {
            pw = get_match_pw(named_port);
        };
        if pw == NULL then {
            error("trying to name a non existent port ", named_port);
        };
        pw.set_port_name(name);
    };

    //get_port_name()
    //for internal use, not expected to be called or extended by the user
    get_port_name(named_port: any_port):string is {
        var pw: port_wrapper_s;
        pw = get_add_pw(named_port);
        if pw == NULL then {
            pw = get_match_pw(named_port);
        };
        if pw == NULL then {
            error("trying to name a non existent port ", named_port);
        };
        return pw.get_port_name();
    };

    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_add_pw(ap: any_port): port_wrapper_s is {
        return add_port_wrappers.first(it.analysis_port == ap);
    };

    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_match_pw(ap: any_port): port_wrapper_s is {
        return match_port_wrappers.first(it.analysis_port == ap);
    };

    private !current_port        : any_port;
    private !current_originator  : any_struct;
    !current_virtual_item        : uvm_scbd_virtual_item;

    report_error : bool; 
    keep soft report_error;


    !failed_candidates  : list (key:it) of uvm_scbd_add_item; 
    !all_items          : list (key:associated_struct) of uvm_scbd_add_item;
    !history            : list (key:associated_struct) of uvm_scbd_add_item;

    !current_match_item : uvm_scbd_match_item;
    !current_candidate  : uvm_scbd_add_item;

    ooo_exclude_matches_and_drops : bool;
      keep soft ooo_exclude_matches_and_drops == FALSE;
    enable_resynch : bool;
      keep soft enable_resynch;
    timeout_value  : time;
      keep soft timeout_value == 0;
    enable_timeout : bool;
      keep soft not enable_timeout; 
    history_limit : uint;
      keep soft history_limit == 10;
    delay_match_period    : uint;
      keep soft delay_match_period == 0;
    delayed_matches_limit : uint;
      keep soft delayed_matches_limit == 0;

    stream_ooo_depth     : uint;
      keep soft stream_ooo_depth == UNDEF;
    match_port_ooo_depth : uint;
      keep soft match_port_ooo_depth == UNDEF;
    add_port_ooo_depth   : uint;
      keep soft add_port_ooo_depth == UNDEF;
    global_ooo_depth     : uint;
      keep soft global_ooo_depth == 1;
    
    // internal fields
    private !fail_analized        : bool;
    private !history_count        : uint;
    private !last_deletable_index : uint;
    private !undeletable_index    : uint;
    private !num_of_deletes       : uint;
    private current_stream_id     : uint;
      keep current_stream_id == UNDEF-1;
    
    !dont_use_pso          : bool;
    error_analysis         : string;
    !error_kind            : uvm_scbd_err_kind_t;
    !cached_matches        : list (key: associated_struct) of uvm_scbd_match_item;
    private history_match  : uint;
    private item_match     : uint;
    !index_justified       : bool;
    
    !failed_item           : uvm_scbd_add_item;

    !err_add_item          : any_struct;
    !err_match_item        : any_struct;

    event scbd_event is @sys.any;
    
    // events - hooks for defining power/reset related behaviour
    event power_down;
    event power_up;
    event reset_started;
    event reset_ended;
    
    !unstable_state : bool;
    
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_err_add_item():any_struct is {
        return err_add_item;
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    get_err_match_item():any_struct is {
        return err_match_item;
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    !add_err_item_lock: bool;
    set_err_add_item(item: any_struct) is {
    	if not add_err_item_lock {
    		err_add_item = item;
    	};
    };
 
    reset_scbd() is empty;
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    !match_err_item_lock: bool;
    set_err_match_item(item: any_struct) is {
    	if not match_err_item_lock {
    		err_match_item = item;
    	};
    };

    // check_timeout()
    // The method is called whenever an item is added to the scoreboard - 
    // checks all items that are currently in the scoreboard waiting for a match.
    // This method is not expected to be called or extended by the user
    check_timeout() is {
        for each (cur_it) in all_items {
            if sys.time < cur_it.timestamp + timeout_value {
                return;
            };

            if cur_it.scbd_status == UNCERTAIN {
                cur_it.scbd_status = DROPPED;
                
                // Uncertain item - been in scoreboard for too long, no legal
                // match is expected for it any more. Drop it.
                // Note - the item was unceratin, dropping it does not suggest
                // a DUT error
                 msg_ended(UVM_SCBD, MEDIUM, "Pending item", cur_it.originator) {
                    it.body_text = append(cur_it.originator,
                                          " dropped because of timeout: \n",
                                          "current time is ", sys.time, 
                                          "\n item timestamp is: ",
                                          cur_it.timestamp, 
                                          "\n timeout value is: ",
                                          timeout_value);
                };
                msg_ended(UVM_SCBD,FULL, "Pending predicted item", 
                          cur_it.associated_struct);

                // Old format message
                scbd_msg(UVM_SCBD, LOW, cur_it.associated_struct,
                                            " was dropped because of timeout: \n",
                                            "current time is ", sys.time, 
                                            "\n item timestamp is: ",
                                            cur_it.timestamp,
                                            "\n timeout value is: ", 
                                            timeout_value);
                
            } else if cur_it.scbd_status == PENDING {
                
                // Pending item - should have been matched. It waited for too
                // long with no match - that's an error.
                error_kind = UVM_SCBD_ERR_TIMEOUT;
                set_err_add_item(cur_it.associated_struct);
                if pre_error({cur_it},{},error_kind) {
                    check UVM_SCBD_ERR_TIMEOUT that FALSE else
                    dut_error(name, " item ", cur_it, " timed out. \n", 
                              "item timestamp: ", cur_it.timestamp, 
                              " current time: ", sys.time, " time out value: ", 
                              timeout_value );
                };
            };
        };
    };

    // set_timeout_value()
    //api to be called by the user
    set_timeout_value(new_value: time) is {
        timeout_value = new_value;
    }; 

    // set_match_port()
    // api, can be called by user to set expected match port of an item
    set_match_port(source_struct: any_struct,new_port: any_port) is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            tmp_uvm_scbd_add_item.match_port = new_port;
            if new_port != NULL then {
                tmp_uvm_scbd_add_item.match_port_name = get_port_name(new_port);
            } else {
                tmp_uvm_scbd_add_item.match_port_name = "NONE";
            };
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };

    // set_item_global_ooo_depth()
    // api, can be called by user to set global value of allowed out-of-order 
    // for this item.
    // Default is 1, meaning - no out of order is expected. First in, first out.
    set_item_global_ooo_depth(source_struct: any_struct, new_val: uint) is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            tmp_uvm_scbd_add_item.global_ooo_depth = new_val;
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };

    // set_item_match_port_ooo_depth()
    // api, can be called by user to set value of allowed out of order per 
    // match port. That is - items comping out of a specifi interface of the DUT.
    // default value is UNDEF
    set_item_match_port_ooo_depth(source_struct: any_struct, new_val: uint) is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            tmp_uvm_scbd_add_item.match_port_ooo_depth = new_val;
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };


    // set_item_add_port_ooo_depth()
    // api, can be called by user to set value of allowed out of order per add port. 
    // That is - items sent to a specific interface of the DUT.
    // default value is UNDEF
    set_item_add_port_ooo_depth(source_struct: any_struct, new_val: uint) is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            tmp_uvm_scbd_add_item.add_port_ooo_depth = new_val;
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };

    // set_item_stream_ooo_depth()
    // api, can be called by user to set value of allowed out of order per stream.
    // default value is UNDEF
    set_item_stream_ooo_depth(source_struct: any_struct, new_val: uint) is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            tmp_uvm_scbd_add_item.stream_ooo_depth = new_val;
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };

    // set_stream_id()
    // api, can be called by user to define the item as being part of a specific 
    // stream. By default there are no streams - all items are considered as one 
    // stream.
    set_stream_id(source_struct: any_struct, stream_id: uint) is {

        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);

        if tmp_uvm_scbd_add_item != NULL then {
            message(UVM_SCBD, HIGH, source_struct,
                    " stream id is set to ", stream_id);
            tmp_uvm_scbd_add_item.stream_id = stream_id;
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ",source_struct,
                      " can not be found in the scoreboard");
            };
        };
    };

    // set_scbd_item_status()
    // api for user to change item's status. typically used for changing 
    // from pending to uncertain or dropped, due to some system event. 
    // input is scbd item
    set_scbd_item_status(item: uvm_scbd_item, status: uvm_scbd_status_t) is {
        if status == MATCHED then {
            error("cannot set item manually to MATCHED");
        };
       
        if item != NULL then {
            if item.scbd_status not in [PENDING,UNCERTAIN] then {
                error("item ", item,
                      " already in final state ",
                      item.scbd_status, ". cannot change it");
            };
            if status == DROPPED and
              item.scbd_status != DROPPED then {
                history_count += 1;
            };
            if status != PENDING and
              item.scbd_status == PENDING then {
                drop_objection(uvm_scbd_empty);
            } else if status == PENDING and
              item.scbd_status != PENDING then {
                raise_objection(uvm_scbd_empty);
            };
            
            message(UVM_SCBD, MEDIUM, item.associated_struct,
                    " status was changed from ", 
                    item.scbd_status, " to ", status,
                    " by set_item_status API call"); 
            item.scbd_status = status; 
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ", item, " can not be found in the scoreboard");
            };
        }; 
        handle_history();
    };

    // set_item_status()
    // api for user to change item's status. typically used for changing 
    // from pending to uncertain or dropped, due to some system event. 
    // input is the source of the scbd item (the item passed to scbd port)
    set_item_status(item: any_struct, status: uvm_scbd_status_t) is {
        if status == MATCHED then {
            error("cannot set item manually to MATCHED");
        };
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(item);
        if tmp_uvm_scbd_add_item != NULL then {
            if tmp_uvm_scbd_add_item.scbd_status not in [PENDING,UNCERTAIN] then {
                error("item ", tmp_uvm_scbd_add_item,
                      " already in final state ",
                      tmp_uvm_scbd_add_item.scbd_status, ". cannot change it");
            };
            if status == DROPPED and
              tmp_uvm_scbd_add_item.scbd_status != DROPPED then {
                history_count += 1;
            };
            if status != PENDING and
              tmp_uvm_scbd_add_item.scbd_status == PENDING then {
                drop_objection(uvm_scbd_empty);
            } else if status == PENDING and
              tmp_uvm_scbd_add_item.scbd_status != PENDING then {
                raise_objection(uvm_scbd_empty);
            };
            
            message(UVM_SCBD, MEDIUM, tmp_uvm_scbd_add_item.associated_struct,
                    " status was changed from ", 
                    tmp_uvm_scbd_add_item.scbd_status, " to ", status,
                    " by set_item_status API call"); 
            tmp_uvm_scbd_add_item.scbd_status = status; 
        } else {
            if not error_tolerant {
                error_kind = UVM_SCBD_ERR_ITEM_NOT_FOUND;
                error(error_kind," ", item, " can not be found in the scoreboard");
            };
        }; 
        handle_history();
    };

    // get_scbd_item()
    // api can be called by users. returns the item in the scoreboard that was 
    // created for source_struct.
    get_scbd_item(source_struct: any_struct): uvm_scbd_add_item is {
        result = all_items.key(source_struct);
    };
    
    get_history_scbd_item(source_struct: any_struct): uvm_scbd_add_item is {
        result = history.key(source_struct);
    };

    // get_scbd_item_index()
    // api, can be called by users. returns the location of source_struct in the 
    // scbd list of items.
    get_scbd_item_index(source_struct: any_struct): uint is {
        result = all_items.key_index(source_struct);
    };

    // get_originator()
    // api, can be called by users. return the items that was written to the scbd
    // add/match port.
    get_originator(source_struct: any_struct): any_struct is {
        var scbd_item: uvm_scbd_add_item;
        scbd_item = all_items.key(source_struct);
        if scbd_item != NULL then {
            result = scbd_item.originator;
        } else if current_match_item.associated_struct == source_struct then {
            result = current_match_item.originator;
        } else {
            result = NULL;
        };
    };

    // get_timestamp()
    // api can be called by the user. return the time that source_struct was added
    // to the scoreboard
    get_timestamp(source_struct: any_struct): time is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);
        if tmp_uvm_scbd_add_item != NULL then {
            result = tmp_uvm_scbd_add_item.timestamp;
        } else {
            result = UNDEF;
        }; 
    };

    // get_match_port()
    // api can be called by the user. return the match port associated with
    // source_struct
    get_match_port(source_struct: any_struct): any_port is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);
        if tmp_uvm_scbd_add_item != NULL then {
            result = tmp_uvm_scbd_add_item.match_port;
        } else if current_match_item!= NULL and 
        current_match_item.associated_struct == source_struct then {
            result = current_match_item.match_port;
        } else {
            result = NULL;
        }; 
    };
    
    // get_key()
    // api can be called by users.
    // the item's key is used for matching items. can be used when replacing the
    // default mathcing algorythm
    get_key(source_struct: any_struct): uint is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(source_struct);
        if tmp_uvm_scbd_add_item != NULL then {
            result = tmp_uvm_scbd_add_item.key; 
        } else {
            tmp_uvm_scbd_add_item = get_history_scbd_item(source_struct);
            if tmp_uvm_scbd_add_item != NULL {
                return tmp_uvm_scbd_add_item.key;
            } else {
                result = UNDEF;
            };
        }; 
    };

    // get_match_key()
    // used internally in the matching algorythm, not expected to be called or
    // extended by the user
    get_match_key(source_struct: any_struct): uint is {
        if current_match_item != NULL and
          current_match_item.associated_struct == source_struct then {
            result = current_match_item.key;
        } else {
            result = UNDEF;
        };
    };


    // get_all_scbd_items
    // Returns all items in the scbd
    get_all_scbd_items() : list of uvm_scbd_add_item is {
        for each in all_items {
            result.add(it);
        };
    };
      
    // get_top_items()
    // api can be called by users. returns the oldest items in the scbd
    get_top_items(count: uint): list of any_struct is {
        if count == UNDEF then {
            return all_items.associated_struct;
        } else if count == 0 then {
            return {};
        } else if count >= all_items.size() then {
            return all_items.associated_struct;
        } else {
            return all_items[0 .. count - 1].associated_struct;
        };
    };

    // get_items_time_window()
    // api can be called by the user. returns a list of all items that were
    // added to the scbd after start_time and before end_time
    get_items_time_window(start_time:time, end_time: time): list of any_struct is {
        var first_idx: uint;
        var last_idx: uint;
        if all_items is empty then {
            return {};
        } else {
            first_idx = all_items.first_index(.timestamp >= start_time);
            if end_time == UNDEF then { 
                last_idx = UNDEF;
            } else {
                last_idx = all_items.first_index(.timestamp > end_time);
            };
            if last_idx == UNDEF then {
                last_idx = all_items.size();
            };
            if first_idx != UNDEF and last_idx > first_idx then {
                return all_items[first_idx..last_idx - 1].associated_struct;
            } else {
                return {};
            };
        };
    };


    // get_scbd_item_status
    // input is the scbd item, the item in all_items lists
    get_scbd_item_status(item: uvm_scbd_item):uvm_scbd_status_t is {
        return item.scbd_status; 
    };

    // get_item_status
    // input is the source of the scbd item, the item written on the scbd port
    get_item_status(item: any_struct):uvm_scbd_status_t is {
        var tmp_uvm_scbd_add_item: uvm_scbd_add_item;
        tmp_uvm_scbd_add_item = get_scbd_item(item);
        if tmp_uvm_scbd_add_item != NULL then {
            return tmp_uvm_scbd_add_item.scbd_status; 
        } else {
            return DROPPED;
        }; 
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    detect_wrapper(ap: any_port): port_wrapper_s is {
        result = get_add_pw(ap);
        if result == NULL then {
            result = get_match_pw(ap);
        };
    };
    
    // pre_error()
    // hook method can be extended by the user. return FLASE to disable checks. 
    // called before each of the checks performed by the scbd.
    pre_error(add_items   : list of uvm_scbd_add_item,
              match_items : list of uvm_scbd_match_item,
              error_kind  : uvm_scbd_err_kind_t): bool is {
        return TRUE;
    };
    
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    report_unmatch_error() is {
      
        var error_message: string;
        failed_item = failed_candidates[0];
        error_kind = UVM_SCBD_ERR_MISMATCH;
        var match_port:= detect_wrapper(current_match_item.match_port).port_name;
        match_port = match_port == "NONE"?"":append(" on port ", match_port );
        var add_port := detect_wrapper(failed_candidates[0].add_port).port_name;
        add_port = add_port == "NONE"?"":append(" on port ", add_port );

        var predicted_from : string;
        if not deep_compare(failed_candidates[0].originator,
                            failed_candidates[0].associated_struct,1) is empty then { 
            predicted_from = append(" predicted from ",
                                    failed_candidates[0].originator,"\n");
        };

        var reconstructed_from : string;
        if not deep_compare(current_match_item.originator,
                            current_match_item.associated_struct,1) is empty then {
            reconstructed_from = append(" reconstructed from ", 
                                        current_match_item.originator,
                                        error_message,"\n");
        };

        var diff: string;
        diff = format_error_message(current_match_item.associated_struct,
                                    failed_candidates[0].associated_struct);
       
        
        set_err_add_item(failed_candidates[0].associated_struct);
        set_err_match_item(current_match_item.associated_struct);
        add_err_item_lock = TRUE;
        match_err_item_lock = TRUE;
        
     
        if pre_error({failed_candidates[0]},
          {current_match_item},UVM_SCBD_ERR_MISMATCH) {
#ifdef SPECMAN_VERSION_13_10_OR_LATER {
            msg_info(UVM_SCBD, LOW, 
                     current_match_item.associated_struct, 
                     failed_candidates[0].associated_struct) {
                it.body_text = append("Attempt to match ", 
                                      current_match_item.associated_struct,
                                      " and ", 
                                      failed_candidates[0].associated_struct, 
                                      " failed");
            };    
};
            // Failed when comparing 
            // item came on ADD port   - failed_candidates[0].associated_struct
            // item came on MATCH port - current_match_item.associated_struct
            check UVM_SCBD_ERR_MISMATCH that FALSE else
              dut_error(name, " Mismatch between \nmatch ",
                        current_match_item.associated_struct, 
                        reconstructed_from, match_port, "\nand add ",
                        failed_candidates[0].associated_struct, 
                        predicted_from, add_port, diff);
        };
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    report_no_candidate_error() is {
        var match_port:= detect_wrapper(current_match_item.match_port).port_name;
        error_kind = UVM_SCBD_ERR_UNKNOWN_ITEM;
        set_err_match_item(current_match_item.associated_struct);
        match_err_item_lock = TRUE;
        if pre_error({},{current_match_item},UVM_SCBD_ERR_UNKNOWN_ITEM) {
            if match_port == "NONE" then {
                check UVM_SCBD_ERR_UNKNOWN_ITEM_NO_PORT that FALSE else
                dut_error(name, " ", current_match_item.associated_struct,
                          " showed with no apparent source\n");
            } else {
                check UVM_SCBD_ERR_UNKNOWN_ITEM that FALSE else
                dut_error(name, " ", current_match_item.associated_struct,
                          " showed on port ", match_port,
                          " with no apparent source\n");
            };
        };
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    may_analyze_failure(): bool is {
        result = search_all();
    };
    
    // format_error_message()
    // hook method, can be extended by the user, to format mismatch error messages
    format_error_message(match_struct: any_struct,
                         add_struct  : any_struct): string is {
        var ls: list of string;
        ls = deep_compare(match_struct,add_struct,20);
        if ls.size()> 1 then {
            result = str_join({ls;"\n"},"\n");
        } else {
            result = "";
        };
        
        if ls.size() == 2 and
          ls[1] ~ "type..." then {
            // there is one difference - compared structs are of different types
            result = append("\nCompared items have different keys");
        } else {    
            var b := result ~ "/--\s+(.*)/";
            if b {
                result = append("\nDifferences: ", $1);
            };
        }; 
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    // This method is called when no match is found for an item written to a
    // match port. 
    //////////////////////////////////////////////////////////////////////////
    report_analyzed_error() is {
        var found_list_name : string;
        var found_match_idx : index;
        if history_match != UNDEF {
            found_list_name = "'history'";
            found_match_idx = history_match;
            failed_item = history[history_match];
        } else {
            found_list_name = "'all_items'";
            found_match_idx = item_match;
            failed_item = all_items[item_match];
        };
        set_err_match_item(current_match_item.associated_struct);
        match_err_item_lock = TRUE;
        var match_port:= detect_wrapper(current_match_item.match_port).port_name;
        
        if failed_item.match_port != current_match_item.match_port and
          failed_item.match_port != NULL then {
            //
            // found mathcing item, but it came through unexpected port
            //
            set_err_add_item(failed_item.associated_struct); 
            error_analysis = append(error_analysis,
                                    " it is predicted to a different port.",
                                    detect_wrapper(failed_item.match_port).
                                      port_name);
            error_kind = UVM_SCBD_ERR_WRONG_PORT; 
            if pre_error({failed_item},{current_match_item},error_kind) {
                check UVM_SCBD_ERR_WRONG_PORT that FALSE else
                dut_error(name, " failure in matching item ", 
                          current_match_item.associated_struct,
                          " on port ", match_port, 
                          "\n\nNote: Found matching item ",
                          failed_item.associated_struct, " from port ",
                          failed_item.add_port_name, " at index ",
                          found_match_idx," in scoreboard ", "list ", 
                          found_list_name, 
                          "\nNot matched because:", error_analysis );
            };
        } else if failed_item.stream_id != current_match_item.stream_id then {
            //
            // found mathcing item, but it belongs to a different stream
            //
            set_err_add_item(failed_item.associated_struct); 
            error_analysis = append(error_analysis,
                                        " it has a different stream_id.");
            error_kind = UVM_SCBD_ERR_WRONG_STREAM_ID;
            
            if pre_error({failed_item},{current_match_item},error_kind) {
                check UVM_SCBD_ERR_WRONG_STREAM_ID that FALSE else
                dut_error(name, " Item ", current_match_item.associated_struct,
                          " on port ", match_port, " cannot be matched\n",
                          "\n\nNote: Found matching item ",
                          failed_item.associated_struct, " from port ",
                          failed_item.add_port_name, " at index ",
                          found_match_idx, " in scoreboard list ", found_list_name,
                          "\nNot matched because:", error_analysis );
            };
        } else if failed_item.scbd_status == MATCHED then {
            //
            // found mathcing item, but it had been marked as matched 
            // ("matched" status typically set by the scbd when a match is found)
            set_err_add_item(failed_item.associated_struct); 
            error_analysis = append(error_analysis," it is already matched.");
            error_kind = UVM_SCBD_ERR_DUPLICATE_MATCH;
            if pre_error({failed_item},{current_match_item},error_kind) {
                check UVM_SCBD_ERR_DUPLICATE_MATCH that FALSE else
                dut_error(name,  " Item ", current_match_item.associated_struct,
                          " on port ",match_port, " cannot be matched\n",
                          "\n\nNote: Found matching item ",
                          failed_item.associated_struct, " from port ",
                          failed_item.add_port_name, " at index ",
                          found_match_idx," in scoreboard ", "list ",
                          found_list_name, "\nNot matched because:", 
                          error_analysis );
            };
        } else if failed_item.scbd_status == DROPPED then {
            //
            // found mathcing item, but it had been marked as dropped
            // typically, marked by dropped by user, or when reached timeout,
            // or limit of out of order (- items passed after it had been matched)
            set_err_add_item(failed_item.associated_struct); 
            error_analysis = append(error_analysis," it is already dropped.");
            error_kind = UVM_SCBD_ERR_ITEM_DROPPED;
            if pre_error({failed_item},{current_match_item},error_kind) {
                check UVM_SCBD_ERR_ITEM_DROPPED that FALSE else
                  // There is a match between 
                  // ADD item failed_item.associated_struct 
                  // MATCH item current_match_item.associated_struct,
                  // but the ADD item is marked as DROPPED
                  dut_error(name,  " Item ", current_match_item.associated_struct,
                            " on port ", match_port, " cannot be matched\n",
                            "\n\nNote: Found matching item ",
                            failed_item.associated_struct, " from port ",
                            failed_item.add_port_name, " at index ",
                            found_match_idx," in scoreboard ", "list ",
                            found_list_name,
                            "\nNot matched because:", error_analysis );
            };
        } else {
            if failed_item.global_ooo_depth <=
              all_items[0..item_match].
               count(.scbd_status == PENDING or
                     not ooo_exclude_matches_and_drops) then {
                //
                // found mathcing item, but there are pending itrms before it.
                // propably - the DUT did not send an item it should have, or -
                // did not keep the right order
                set_err_add_item(all_items[0..item_match].
                                 first(.scbd_status == PENDING or
                                       not ooo_exclude_matches_and_drops).
                                 associated_struct);
                if failed_item.global_ooo_depth == 1 then {
                    error_analysis = append(error_analysis,
                                            " there are pending items before it.");
                } else {
                    error_analysis = append(error_analysis,
                                            " its global_ooo_depth is too small.");
                };
            } else if failed_item.match_port_ooo_depth <=
              all_items[0..item_match].
              count((.scbd_status == PENDING or
                     not ooo_exclude_matches_and_drops) and
                    .match_port == failed_item.match_port) then {
                set_err_add_item(all_items[0..item_match].
                                 first((.scbd_status == PENDING or
                                        not ooo_exclude_matches_and_drops) and
                                       .match_port == failed_item.match_port).
                                                associated_struct);
                if failed_item.match_port_ooo_depth == 1 then {
                    error_analysis = append(error_analysis,
                                            " there are pending items predicted ",
                                            "to the same port before it.");
                } else {
                    error_analysis = append(error_analysis,
                                            " its match_port_ooo_depth is too ",
                                            "small.");
                };
            } else if failed_item.stream_ooo_depth <=
              all_items[0..item_match].
              count((.scbd_status == PENDING or
                     not ooo_exclude_matches_and_drops) and
                    .match_port == failed_item.match_port and
                    .add_port == failed_item.add_port and
                    .stream_id == failed_item.stream_id) then {
                set_err_add_item(all_items[0..item_match].
                                 first((.scbd_status == PENDING or
                                        not ooo_exclude_matches_and_drops) and
                                       .match_port == failed_item.match_port and
                                       .stream_id == failed_item.stream_id and
                                       .add_port == failed_item.add_port).
                                                      associated_struct);
                if failed_item.stream_ooo_depth == 1 then {
                    error_analysis = append(error_analysis,
                                            " there are pending items in the ",
                                            "same stream before it.");
                } else {
                    error_analysis = append(error_analysis,
                                            " its stream_ooo_depth is too small.");
                };
            } else if failed_item.add_port_ooo_depth <=
              all_items[0..item_match].
              count((.scbd_status == PENDING or 
                     not ooo_exclude_matches_and_drops) and
                    .match_port == failed_item.match_port and
                    .add_port == failed_item.add_port) then {
                set_err_add_item(all_items[0..item_match].
                                 first((.scbd_status == PENDING or
                                        not ooo_exclude_matches_and_drops) and
                                       .match_port == failed_item.match_port and
                                       .add_port == failed_item.add_port).
                                                      associated_struct);
                if failed_item.add_port_ooo_depth == 1 then {
                    error_analysis = append(error_analysis,
                                            " there are pending items from the ",
                                            "same port before it.");
                } else {
                    error_analysis = append(error_analysis,
                                            " its add_port_ooo_depth is too small.");
                };
            };
            
            error_kind = UVM_SCBD_ERR_ITEM_MISPLACED;
            if not ooo_exclude_matches_and_drops {
                error_analysis = append(error_analysis,
                                        "\n\nNOTE: matched and dropped items ",
                                        "were included in the calculation!");
                error_analysis = append(error_analysis,
                                        "\n      If this behavior is not desired,");
                error_analysis = append(error_analysis,
                                        "\n      change ",
                                        "ooo_exclude_matches_and_drops to TRUE");
            }; 
            if pre_error({failed_item},{current_match_item},error_kind) {
                check UVM_SCBD_ERR_ITEM_MISPLACED that FALSE else
                  // There is a match between 
                  // ADD item failed_item.associated_struct 
                  // MATCH item current_match_item.associated_struct,
                  // but there are PENDING items before the MATCH item
                  dut_error(name, " Item ", current_match_item.associated_struct,
                          " on port ", match_port, " cannot be matched\n",
                          "\nNote: Found matching item ",
                          failed_item.associated_struct, " from port ",
                          failed_item.add_port_name, " at index ",
                          found_match_idx, " in scoreboard ", "list ", 
                          found_list_name, 
                          "\nNot matched because:", error_analysis );
            };
        };
        add_err_item_lock = TRUE;
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    generic_add(on_port: any_port, originator: any_struct) is {
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    generic_match(on_port: any_port, 
                  originator: any_struct) : uvm_scbd_virtual_item is {
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE: 
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    private create_match_item(processed_struct: any_struct) is {
        current_match_item = cached_matches.key(processed_struct);
        if current_match_item == NULL then {
            if cached_matches is not empty {
                check UVM_SCBD_ERR_TOO_MANY_DELAY_MATCHES that cached_matches.size() <= delayed_matches_limit else
                  dut_error("too many delay matches: ",
                            dec(cached_matches.size())," while limit is ",
                            dec(delayed_matches_limit));
            };
            current_match_item = new uvm_scbd_match_item with {
                .stream_id = current_stream_id;
                .timestamp = sys.time;
                .originator = current_originator;
                .associated_struct = processed_struct;
                .match_port = current_port;
                .scbd_virtual_item = current_virtual_item;
                .key = compute_key(processed_struct);
            };
            cached_matches.add(current_match_item);
            if current_port != NULL then {
                current_match_item.match_port_name = 
                  get_port_name(current_port);
            };
            current_match_item.add_port_name = "NONE";
          
        }; 
    }; 

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    private create_add_item(predicted_item: any_struct): uvm_scbd_add_item is {
        result = new uvm_scbd_add_item with {
            .timestamp = sys.time;
            .add_port = current_port;
            .associated_struct = predicted_item;
            .match_port = NULL;
            .originator = current_originator;
            .scbd_status = PENDING;
            .stream_id = UNDEF-1;
            .match_port_ooo_depth = match_port_ooo_depth;
            .add_port_ooo_depth = add_port_ooo_depth;
            .global_ooo_depth = global_ooo_depth;
            .stream_ooo_depth = stream_ooo_depth;
        };

        if current_port != NULL then {
            result.add_port_name = get_port_name(current_port);
        };
        result.match_port_name = "NONE";
        raise_objection(uvm_scbd_empty);
    };

    // is_matching()
    // hook method, can be extended by the user
    // returns TRUE if two items are matching. the default match algorithm -
    // compare the items keys.
    is_matching(add_item: any_struct, match_item: any_struct): bool is {
        var add_key: uint;
        var match_key: uint;
        add_key = get_key(add_item);
        match_key = get_match_key(match_item); 
        if add_key == UNDEF or match_key == UNDEF then {
            error("add ",add_item," or match ",match_item," item has no key");
        };
        return (add_key == match_key);
    };

    // match_found()
    // hook method, can be extended by the user. define activities to be performed
    // after the scbd matches two items.
    match_found(add_item: any_struct,
                add_port: any_port,
                match_item: any_struct,
                match_port:any_port) is empty;

    // add_to_scbd()
    // api - to be called by the user when replacing the default predict method.
    // called by the default predict method, when an item is written to the add
    // port. 
    add_to_scbd(predicted_item: any_struct) is {
        scbd_msg(UVM_SCBD, LOW, predicted_item, " is added to the scoreboard");
        if enable_timeout then {
            check_timeout();
        };
        var current_add_item: uvm_scbd_add_item;
        current_add_item = create_add_item(predicted_item);
        current_add_item.key = compute_key(predicted_item);

        if all_items.key(current_add_item.associated_struct) != NULL {
            all_items.key(current_add_item.associated_struct).duplicate_item = TRUE;
            current_add_item.duplicate_item = TRUE;
        };  
        all_items.add(current_add_item);
        
        current_add_item.scbd_virtual_item = current_virtual_item;
        current_virtual_item.scbd_all_items.add(current_add_item);
        
        if current_add_item.originator != predicted_item {
            msg_transformed(UVM_SCBD, MEDIUM, "Created predicted item",
                            current_add_item.originator, predicted_item);
            msg_started(UVM_SCBD, FULL, "Pending predicted item", current_add_item)
              {it.parent = current_add_item.originator};
        };
    };

    // used internally, not expected to be called or extended by users
    cache_in_scbd_stream(predicted_item: any_struct,stream_id: uint) is {
        current_stream_id = stream_id;
        create_match_item(predicted_item);
        current_stream_id = UNDEF-1;
    };

    
    look_for_match_in_cached_matches() is {
        var loop_index  : int = 0;
        var found_match : bool = FALSE;

        // first go over PENDING items
        while loop_index < cached_matches.size() {
            if cached_matches[loop_index].scbd_status != PENDING {
                loop_index += 1;
                continue;
            };
            create_match_item(cached_matches[loop_index].associated_struct);
            if test_match(TRUE) then {
                do_match(report_error,FALSE);
                delete_cached_match(cached_matches[loop_index].associated_struct);
                found_match = TRUE;
            } else {
                loop_index += 1;
            };
        };
        // go over other items, not pending
        if not found_match {
            loop_index = 0;
            while loop_index < cached_matches.size() {
                if cached_matches[loop_index].scbd_status == PENDING {
                    loop_index += 1;
                    continue;
                };
                create_match_item(cached_matches[loop_index].associated_struct);
                if test_match(TRUE) then {
                    do_match(report_error,FALSE);
                    delete_cached_match(cached_matches[loop_index].associated_struct);
                    found_match = TRUE;
                } else {
                    loop_index += 1;
                };
            };    
        };
    };
    
    
    // delay_match_in_scbd()
    // api, can be called by the users. supporting cases when the add item 
    // enters the scbd after the match item.
    // whenever an item is added to the scbd - cached items are checked
    // for a match.
    delay_match_in_scbd(predicted_item: any_struct) is {
        if predicted_item != NULL then {
            message(UVM_SCBD,HIGH,predicted_item,
                    " is delay matched in the scoreboard");
            create_match_item(predicted_item);
        };
        look_for_match_in_cached_matches();
    };

    // delay_match_in_scbd_stream()
    // api, can be called by the users. supporting cases when the add item 
    // enters the scbd after the match item.
    // whenever an item is added to the scbd - cached items are checked 
    // for a match.
    delay_match_in_scbd_stream(predicted_item: any_struct,
                               stream_id: uint) is {
        if predicted_item != NULL then {
            message(UVM_SCBD, MEDIUM, predicted_item,
                    " is delay matched in the scoreboard");
            cache_in_scbd_stream(predicted_item,stream_id);
        };
        look_for_match_in_cached_matches();
    };

    // test_match_in_scbd()
    // api, can be called by users.
    // tset if a match exists in the scoreboard, if so - puts the match item in 
    // the cache.
    test_match_in_scbd(predicted_item: any_struct):bool is {
        create_match_item(predicted_item);
        return test_match(TRUE);
    };


    // test_match_in_scbd_stream()
    // api, can be called by users.
    // tset if a match exists in the scoreboard, if so - puts the match item in 
    // the cache.
    test_match_in_scbd_stream(predicted_item: any_struct,
                              stream_id: uint): bool is {
        cache_in_scbd_stream(predicted_item,stream_id);
        return test_match(TRUE);
    };

    
    // used by the interconnect
    multi_match_in_scbd(predicted_item: any_struct,
                        stream_id     : uint,
                        port          : any_port,
                        report_error : bool): list of any_struct is {
        current_port = port;
        cache_in_scbd_stream(predicted_item,stream_id);
        result = do_multi_match(report_error,FALSE);
        delete_cached_match(predicted_item);
    };

    // match_in_scbd()
    // api, can be called by user.
    // by default - called by the reconstruct method, whenever an item is written
    // to a match port. looking in the scbd for an item matching the predicted_item
    match_in_scbd(predicted_item : any_struct) is {
        if current_originator != predicted_item {
            msg_transformed(UVM_SCBD,MEDIUM, "Created reconstructed item",
                            current_originator, predicted_item);
        };
        
        scbd_msg(UVM_SCBD, LOW, predicted_item,
                " is matched in the scoreboard");

        if enable_timeout then {
            check_timeout();
        };

        for each in cached_matches {
            if predicted_item != it.associated_struct {
                create_match_item(it.associated_struct);
                if test_match(TRUE) then {
                    do_match(report_error,FALSE);
                    delete_cached_match(it.associated_struct);
                };
            };
        };
        create_match_item(predicted_item);
        do_match(report_error,FALSE);
        delete_cached_match(predicted_item);
    };

    // match_in_scbd_stream()
    // api, can be called by user.
    // looking in the scbd for an item matching the predicted_item
    match_in_scbd_stream(predicted_item: any_struct,stream_id: uint) is {
        scbd_msg(UVM_SCBD, LOW, predicted_item, 
                 " is matched in the scoreboard");
        for each in cached_matches {
            if predicted_item != it.associated_struct {
                create_match_item(it.associated_struct);
                if test_match(TRUE) then {
                    do_match(report_error,FALSE);
                    delete_cached_match(it.associated_struct);
                };
            };
        };
        cache_in_scbd_stream(predicted_item,stream_id);
        message(UVM_SCBD, HIGH, predicted_item, " stream id is set to ",
                stream_id);
        do_match(report_error,FALSE);
        delete_cached_match(predicted_item);
    };

    get_matching_item(predicted_item: any_struct):any_struct is {
        create_match_item(predicted_item);
        return get_match();
    };

    get_matching_item_in_stream(predicted_item: any_struct,
                                stream_id: uint):any_struct is {
        cache_in_scbd_stream(predicted_item,stream_id);
        return get_match();
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    private search_all(): bool is {
        history_match = UNDEF;
        item_match = UNDEF;
        for each in history do {
            if is_matching(it.associated_struct,
                           current_match_item.associated_struct) then {
                history_match = index;
                return TRUE;
            };
        };

        for each in all_items {
            if complete_match(it,TRUE) then { 
                item_match = index;
                return TRUE;
            };
        };

        for each in all_items {
            if is_matching(it.associated_struct,
                           current_match_item.associated_struct) then { 
                item_match = index;
                return TRUE;
            };
        };
    };

    // delete_cached_item()
    // api, can be called by users.
    // remove an item, after it was matched, from the cache. typically - called
    // after tested item for a match
    delete_cached_match(predicted_item: any_struct) is {
        var k_i: uint;
        k_i = cached_matches.key_index(predicted_item);
        if k_i != UNDEF then {
            cached_matches.delete(cached_matches.key_index(predicted_item));
        };
    };

    // compute_standard_key()
    // implementing the default key calculation, not expected to be called or
    // extended by users
    compute_standard_key(keyed_struct: any_struct): uint is {
        var add_bits: uint;
        var bit_list: list of bit;
        bit_list = pack(NULL,keyed_struct);
        add_bits = bit_list.size()%8;
        if add_bits > 0 then {
            bit_list.resize( bit_list.size() + 8 - add_bits,TRUE,0,TRUE);
        };
        if bit_list is empty {
            warning("Scoreboard data item ", keyed_struct,
                    " has no physical fields, Without physical fields - all items are considered identical");
        } else {
            result = bit_list.crc_32(0,bit_list.size()/8);
            if result == UNDEF {
                result = 12;
            };
        };
    };

    // compute_key()
    // hook methods, for users to extend. replacing the default key calculation.
    // the items keys are used for comparing items. identical keys == matching items.
    compute_key(keyed_struct: any_struct): uint is {
        result = compute_standard_key(keyed_struct);
    }; 


    private unify_virtuals(artificial: uvm_scbd_virtual_item,
                           actual: uvm_scbd_virtual_item) is {
        if artificial == actual then {
            return;
        };
        for each in artificial.scbd_all_items do {
            it.scbd_virtual_item = actual;
            actual.scbd_all_items.add(it);
        };
        current_virtual_item = actual;
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    port_match(add_item: uvm_scbd_item,
               match_item:uvm_scbd_item):bool is {
        return (add_item.match_port == NULL or
        add_item.match_port == match_item.match_port);
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    add_port_match(add_item1: uvm_scbd_add_item,
                   add_item2:uvm_scbd_add_item):bool is {
        return (add_item1.add_port == add_item2.add_port);
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    stream_match(add_item: uvm_scbd_item,match_item:uvm_scbd_item):bool is {
        return ((add_item.stream_id == match_item.stream_id) or 
        (add_item.stream_id == UNDEF - 1) or
        (match_item.stream_id == UNDEF - 1));
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    // called after a match was found. all items added to the scbd before 
    // the matched item - marked as dropped, maintaining first-in-first-out
    // ordering.
    //////////////////////////////////////////////////////////////////////////
    private mark_drops(match_index: uint) is {
        var handle_history_flag: bool;
        var global_ooo: uint = 1;
        var port_ooo: uint = 1;
        var add_port_ooo: uint = 1;
        var stream_ooo: uint = 1;

        handle_history_flag = FALSE;
        if match_index == 0 then {
            return;
        };

        for i from match_index - 1 down to 0 do {
            if all_items[i].scbd_status == PENDING or
              not ooo_exclude_matches_and_drops {
                global_ooo += 1;
                if port_match(all_items[match_index],all_items[i]) then {
                    port_ooo += 1;
                    if add_port_match(all_items[match_index],all_items[i]) then {
                        add_port_ooo += 1;
                        if stream_match(all_items[match_index],all_items[i]) then {
                            stream_ooo += 1;
                        };
                    };
                };
            };
            if all_items[i].scbd_status == UNCERTAIN then {
                if ooo_exclude_matches_and_drops then {
                    if ((global_ooo >= max(all_items[match_index].global_ooo_depth,
                                           all_items[i].global_ooo_depth)) or
                          (port_match(all_items[match_index],all_items[i]) and
                             port_ooo >= max(all_items[match_index].match_port_ooo_depth,
                                             all_items[i].match_port_ooo_depth)) or
                          (stream_match(all_items[match_index],all_items[i]) and
                             stream_ooo >= max(all_items[match_index].stream_ooo_depth,
                                               all_items[i].stream_ooo_depth)) or 
                          (add_port_match(all_items[match_index],
                                          all_items[i]) and
                             add_port_ooo >= max(all_items[match_index].add_port_ooo_depth,
                                                 all_items[i].add_port_ooo_depth))) then {
                        
                        // "adding" process ended with drop due to ooo depth
                        msg_ended(UVM_SCBD,MEDIUM, "Pending item", all_items[i].originator) {
                            it.body_text = append(all_items[i].originator,
                                                  " was dropped because it is out of ooo depth :",
                                                  "\ncurrent match index ", 
                                                  match_index,
                                                  "\n item index is: ", i, 
                                                  "\n ooo depth value is: ",
                                                  max(all_items[match_index].global_ooo_depth,
                                                      all_items[i].global_ooo_depth));
                        };
                        msg_ended(UVM_SCBD,FULL, "Pending predicted item", all_items[i]);

                        
                        scbd_msg(UVM_SCBD, MEDIUM, all_items[i].associated_struct,
                                " was dropped because it is out of ",
                                "ooo depth : \ncurrent match index ",
                                match_index, "\n item index is: ", i,
                                "\n ooo depth value is: ",
                                max(all_items[match_index].global_ooo_depth,
                                    all_items[i].global_ooo_depth));
                        all_items[i].scbd_status = DROPPED;
                        history_count += 1;
                        handle_history_flag= TRUE;
                    };
                } else {
                    if ((global_ooo > max(all_items[match_index].global_ooo_depth,
                                          all_items[i].global_ooo_depth)) or
                          (port_match(all_items[match_index],all_items[i]) and
                             port_ooo > max(all_items[match_index].match_port_ooo_depth,
                                            all_items[i].match_port_ooo_depth)) or
                          (stream_match(all_items[match_index],all_items[i]) and
                             stream_ooo > max(all_items[match_index].stream_ooo_depth,
                                              all_items[i].stream_ooo_depth)) or 
                    (add_port_match(all_items[match_index],all_items[i]) and 
                       add_port_ooo > max(all_items[match_index].add_port_ooo_depth,
                                          all_items[i].add_port_ooo_depth))) then {
                        // "adding" process ended with drop due to ooo depth
                        msg_ended(UVM_SCBD,MEDIUM, "Pending item", all_items[i].originator) {
                            it.body_text = append(all_items[i].originator,
                                                  " was dropped because it is out of ooo depth :",
                                                  "\n    current match index ", match_index,
                                                  "\n    item index is: ", i, 
                                                  "\n    ooo depth value is: ",
                                                  max(all_items[match_index].global_ooo_depth,
                                                      all_items[i].global_ooo_depth));
                        };
                        msg_ended(UVM_SCBD,FULL, "Pending predicted item", all_items[i]);
                        
                        scbd_msg(UVM_SCBD, MEDIUM, all_items[i].associated_struct,
                                " was dropped because it is out of ",
                                "ooo depth : \ncurrent match index ",
                                match_index, "\n item index is: ", i,
                                "\n ooo depth value is: ",
                                max(all_items[match_index].global_ooo_depth,
                                    all_items[i].global_ooo_depth));
                        all_items[i].scbd_status = DROPPED;
                        history_count += 1;
                        handle_history_flag= TRUE;
                    };
                };
            } else if all_items[i].scbd_status == PENDING and 
            ((global_ooo > max(all_items[match_index].global_ooo_depth,
                               all_items[i].global_ooo_depth)) or
               (port_match(all_items[match_index],all_items[i]) and
                  ((port_ooo > max(all_items[match_index].match_port_ooo_depth,
                                   all_items[i].match_port_ooo_depth)) or
                     ((add_port_match(all_items[match_index],all_items[i]) and
                         ((add_port_ooo > max(all_items[match_index].add_port_ooo_depth,
                                              all_items[i].add_port_ooo_depth)) or
                            (stream_match(all_items[match_index],all_items[i]) and
                               stream_ooo > max(all_items[match_index].stream_ooo_depth,
                                                all_items[i].stream_ooo_depth)))))))) 
            then {
                error_kind = UVM_SCBD_ERR_ITEM_MISPLACED;
                set_err_add_item(all_items[i].associated_struct);
                add_err_item_lock = TRUE;
                if pre_error({all_items[i]},{},error_kind) {
                    check UVM_SCBD_ERR_ITEM_MISPLACED_DROP that FALSE else
                      dut_error(name, " Item ", all_items[i], " at index ", i,
                                " is out of ooo depth while still PENDING. ",
                                "last match index was: ", match_index);
                };
            };
        };
        if handle_history_flag then {
            handle_history();
        };
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    private handle_history() is {
        if all_items is empty then {
            return;
        };
        if ooo_exclude_matches_and_drops then {
            while history_count > 0 {
                last_deletable_index = all_items.first_index(
                    .scbd_status == MATCHED or
                    .scbd_status == DROPPED);
                if last_deletable_index != UNDEF then {
                    if history_limit > 0 {
                        history.add(all_items[last_deletable_index]);
                    };
                    if all_items[last_deletable_index].duplicate_item {
                        all_items.delete(last_deletable_index);
                    } else {
                        all_items.delete(last_deletable_index);
                    };
                };
                history_count -= 1;
            }; 
            if history.size() >= history_limit * 2 then {
                num_of_deletes = min(history.size() - history_limit,history.size());
                history = history[num_of_deletes..];
            };
        } else {
            var absolute_undeletable_index := all_items.first_index(
                .scbd_status == PENDING);
            undeletable_index = all_items.first_index(.scbd_status != MATCHED and
                                                      .scbd_status != DROPPED);
            if absolute_undeletable_index!= UNDEF and
              undeletable_index != UNDEF and
              absolute_undeletable_index - undeletable_index > UNCERTAIN_MAX_COUNT {
                all_items[undeletable_index].scbd_status = DROPPED;
            };
            if undeletable_index != 0 then {
                if undeletable_index == UNDEF then {
                    undeletable_index = all_items.size();
                };
                last_deletable_index = undeletable_index - 1;
                history.add(all_items[0..last_deletable_index]);
                all_items = all_items[undeletable_index..];
            };
        };
        if history_count >= history_limit * 2 then {
            num_of_deletes = min(history_count - history_limit,history.size());
            history = history[num_of_deletes..];
            history_count -= num_of_deletes;
        };
    };
    external_handle_match(item: any_struct) is {
        if all_items.key(item) != NULL {
            handle_match(all_items.key(item));
        };
    };
    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    // This method is called when a match was found
    //////////////////////////////////////////////////////////////////////////
    private handle_match(current_candidate: uvm_scbd_add_item) is {
       
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
        msg_info(UVM_SCBD, LOW, "Found a match",
                 current_candidate.originator, 
                 current_match_item.originator) {
                    it.body_text = append("between ",
                                          current_candidate.originator, 
                                          " and ",
                                          current_match_item.originator);
                };
};
        msg_ended(UVM_SCBD,MEDIUM, "Pending item", current_candidate.originator);
        msg_ended(UVM_SCBD,FULL,   "Pending predicted item", current_candidate);
        
        scbd_msg(UVM_SCBD, LOW, current_candidate.originator,
                " matched with ", current_match_item.originator);
        match_found(current_candidate.associated_struct,
                    current_candidate.add_port,
                    current_match_item.associated_struct,
                    current_match_item.match_port);
        if current_candidate.scbd_status == PENDING then {
            drop_objection(uvm_scbd_empty);
        };
        current_candidate.scbd_status = MATCHED;
        current_candidate.match_item = current_match_item;
        current_match_item.scbd_status = MATCHED;
        current_match_item.add_item = current_candidate;
        history_count += 1;
        mark_drops(all_items.key_index(current_candidate.associated_struct));
        handle_history();
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    // The method is called when two items are matching, and checks if the
    // matching order is in expected location in scbd list, obeying ordering 
    // rules.
    //////////////////////////////////////////////////////////////////////////
    private justify_index(candidate_index:uint): bool is {
        var head: uint;
        var stream_distance: uint;
        var port_distance: uint;
        var add_port_distance: uint;
        var global_distance: uint;

        index_justified = FALSE;

        if candidate_index == 0 then {
            index_justified = TRUE;
            return TRUE;
        };

        var justified_candidate: uvm_scbd_add_item;
        justified_candidate = all_items[candidate_index];
        if justified_candidate.stream_ooo_depth == UNDEF and 
        justified_candidate.match_port_ooo_depth == UNDEF and 
        justified_candidate.add_port_ooo_depth == UNDEF and 
        justified_candidate.global_ooo_depth == UNDEF then {
            index_justified = TRUE;
            return TRUE;
        };

        head = all_items.first_index(it.scbd_status == PENDING);
        if head == UNDEF or head >= candidate_index then {
            index_justified = TRUE;
            return TRUE;
        };

        for i from candidate_index - 1 down to head do {
            var indexed_candidate: uvm_scbd_add_item;
            indexed_candidate = all_items[i];
            if not ooo_exclude_matches_and_drops or
              indexed_candidate.scbd_status == PENDING then { 
                if port_match(indexed_candidate,justified_candidate) then {
                    port_distance += 1;
                    if port_distance >= max(indexed_candidate.match_port_ooo_depth,
                                            justified_candidate.match_port_ooo_depth) then {
                        return FALSE;
                    };
                    if add_port_match(indexed_candidate,justified_candidate) then {
                        if stream_match(indexed_candidate,justified_candidate) then {
                            stream_distance += 1;
                            if stream_distance >= 
                              max(indexed_candidate.stream_ooo_depth,
                                  justified_candidate.stream_ooo_depth) then {
                                return FALSE;
                            };
                        };
                        add_port_distance += 1;
                        if add_port_distance >=
                          max(indexed_candidate.add_port_ooo_depth,
                              justified_candidate.add_port_ooo_depth) then {
                            return FALSE;
                        };
                    };
                };
                global_distance += 1;
                if global_distance >=
                  max(indexed_candidate.global_ooo_depth,
                      justified_candidate.global_ooo_depth) then {
                    return FALSE;
                };
            }; 
        };
        index_justified = TRUE;
        return TRUE;
    };



    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    private complete_match(candidate: uvm_scbd_add_item,
                           actual_match: bool) : bool is {
        if ((candidate.scbd_status in [PENDING,UNCERTAIN]) and
              (stream_match(candidate,current_match_item)) and
              (port_match(candidate,current_match_item))) then {
            if (is_matching(candidate.associated_struct,
                            current_match_item.associated_struct) or
                  not actual_match) then {
                return TRUE;
            } else {
                if not failed_candidates.key_exists(candidate) {
                    failed_candidates.add(candidate);
                };
                return FALSE;
            };
        } else {
            return FALSE;
        };
    };

    // do_match()
    // the main method performing the match. the method is not expected 
    // to be called or extended by the user. 
    do_match(report_error: bool, resynch: bool) is {

        var match_index: uint;
        var change_state_index: uint;
        var change_state_candidate: uvm_scbd_add_item;
        failed_candidates.clear();

        if not resynch {
#ifdef SPECMAN_VERSION_11_10_OR_LATER {
           msg_info(UVM_SCBD, MEDIUM, "Looking for a match for",
                 current_match_item.originator );
};
        };
                
        // find the first item matching the current_match_item
        match_index = all_items.first_index(complete_match(it,TRUE));
        
        if ((match_index != UNDEF) and justify_index(match_index)) then {
            
            // found an accurate match
            
            current_candidate = all_items[match_index];
            unify_virtuals(current_match_item.scbd_virtual_item,
                           current_candidate.scbd_virtual_item);

            if current_candidate.scbd_status == UNCERTAIN then {
                change_state_index = all_items[match_index+1..].
                  first_index((complete_match(it,TRUE) and it.scbd_status == PENDING) or
                                not justify_index(index+match_index+1));
                if change_state_index != UNDEF and index_justified{
                    change_state_index += match_index + 1;
                    change_state_candidate = all_items[change_state_index];
                    if change_state_candidate.scbd_status == PENDING then {
                        drop_objection(uvm_scbd_empty);
                        change_state_candidate.scbd_status = UNCERTAIN;
                        message(UVM_SCBD, HIGH, 
                                change_state_candidate.associated_struct,
                                " was marked uncertain because a previous identical ",
                                "uncertain item was marked as matched");
                    };
                };
            };
            handle_match(current_candidate); 
        } else {
            
            // no matching item found 
            if report_error then { 
                error_analysis = "";
                if may_analyze_failure() then {
                    report_analyzed_error();
                } else if failed_candidates is not empty then {
                    report_unmatch_error();
                } else {
                    report_no_candidate_error();
                };
                if enable_resynch and not resynch then {
                    // give it another try. mark items as uncertain, 
                    // and try to match again
                    for each in failed_candidates do {
                        if it.scbd_status == PENDING then {
                            drop_objection(uvm_scbd_empty);
                        };
                        it.scbd_status = UNCERTAIN;
                        message(UVM_SCBD,HIGH,it.associated_struct,
                                " was marked uncertain because of resynch process");
                    };
                    do_match(FALSE,TRUE);
                };
            } else {
                // no match, no report. 
                if may_analyze_failure() then {
                    if history_match != UNDEF {
                        failed_item = history[history_match];
                    } else {
                        failed_item = all_items[item_match];
                    };
                } else if failed_candidates is not empty then {
                    failed_item = failed_candidates[0];
                } else {
                    failed_item = NULL;
                };
            };
        }; 
    };

    // used by the interconnect
    do_multi_match(report_error: bool,resynch: bool): list of any_struct is {

        var match_index: list of uint;
        failed_candidates.clear();

        // match loop
        for each in all_items {
            if complete_match(it,TRUE) {
                match_index.add(index);
            };
        };
        for each in (match_index) {
            if justify_index(it) then {
                result.add(all_items[it].associated_struct);
            };
        };

        if result is empty and not report_error {
            report_unmatch_error();
        };
    
        if result is empty and report_error {
            error_analysis = "";
            if may_analyze_failure() then {
                report_analyzed_error();
            } else if failed_candidates is not empty then {
                report_unmatch_error();
            } else {
                report_no_candidate_error();
            };
        } else {
            if may_analyze_failure() then {
                if history_match != UNDEF {
                    failed_item = history[history_match];
                } else {
                    failed_item = all_items[item_match];
                };
            } else if failed_candidates is not empty then {
                failed_item = failed_candidates[0];
            } else {
                failed_item = NULL;
            };
        }; 
    };

    // test_match()
    // used internally, not to be called or extended by users 
    test_match(actual_match: bool):bool is {

        var match_index: uint;
        match_index = all_items.first_index(complete_match(it,actual_match));
        if ((match_index != UNDEF) and justify_index(match_index)) then {
            return TRUE;
        } else {
            return FALSE;
        };
    };

    // get_match()
    // used internally, not to be called or extended by users 
    get_match():any_struct is {
        var match_index: uint;
        match_index = all_items.first_index(complete_match(it,TRUE));
        if ((match_index != UNDEF) and justify_index(match_index)) then {
            return all_items[match_index].associated_struct;
        } else {
            return NULL;
        };
    };
    
    // check_scbd_empty()
    // used internally, not to be called or extended by users 
    // call at the end of the test.
    check_scbd_empty() is {
        delay_match_in_scbd(NULL);
        if cached_matches.scbd_status.has(it == PENDING) then {
            error_kind = UVM_SCBD_ERR_NOT_EMPTY;
            set_err_match_item(cached_matches[0].associated_struct);
            match_err_item_lock = TRUE;
            if pre_error({},
              cached_matches.as_a(list of uvm_scbd_match_item),error_kind) {
                check UVM_SCBD_ERR_NOT_EMPTY_CACHED that FALSE else
                dut_error(name, 
                          " Cached matches not empty. \nItems still pending: ",
                          cached_matches.associated_struct);
            };
        };

        if all_items.scbd_status.has(it == PENDING) then {
            error_kind = UVM_SCBD_ERR_NOT_EMPTY;
            set_err_add_item(all_items.first(.scbd_status == PENDING).associated_struct);
            add_err_item_lock = TRUE;
            if pre_error(all_items.all(.scbd_status == PENDING),{},error_kind) {
                check UVM_SCBD_ERR_NOT_EMPTY that FALSE else
                dut_error(name, " Scoreboard not empty. \nItems still pending: ",
                          all_items.all(.scbd_status == PENDING).associated_struct);
            };
        };
    };
    check() is also {
        check_scbd_empty();
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    associate_ih_with_port(ih:uvm_scbd_item_handler_s,p: any_port) is {
        var port_wrapper: port_wrapper_s;
        port_wrapper = detect_wrapper(p);
        port_wrapper.item_handler = ih;
        ih.scoreboard = port_wrapper.scbd;
        ih.port = p;
        ih.scoreboard.item_handlers.add(ih);
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    create_wrapper(is_add: bool, p: any_port) is {
        var new_port_wrapper: port_wrapper_s = new;
        new_port_wrapper.analysis_port = p;
        new_port_wrapper.scbd = me;
        if is_add {
            add_port_wrappers.add(new_port_wrapper);
        } else {
            match_port_wrappers.add(new_port_wrapper);
        };
    };
};

define <scbd_declare_match_port'struct_member> "scbd_port <name>[ ]:[ ]match <type>" as {
    <name>: in interface_port of tlm_analysis of <type> using prefix=<name>_ is instance;
    <name>_write(s: <type>) is {
        if dont_use_pso then {
            var v: uvm_scbd_virtual_item;
            v = new;
            compute(get_match_pw(<name>).generic_match_item(v,s,report_error));
        } else {
            get_match_pw(<name>).handle_transaction(s);
        };
    };

    generic_match(on_port: any_port,originator: any_struct): uvm_scbd_virtual_item is also {
        if on_port == <name> {
            <name>_reconstruct(originator.as_a(<type>));
        };
        result = current_virtual_item;
    };

    <name>_reconstruct(originator: <type>) is {
        match_in_scbd(originator);
    };

    post_generate() is also {
        create_wrapper(FALSE,<name>);
    };
};

define <scbd_declare_match_port_for_extend'struct_member> "scbd_port <port'name>[ ]:[ ]match <type> using <method'name>" as {
    scbd_port <port'name>: match <type>;
    <port'name>_reconstruct(originator: <type>) is only {
        <method'name>(originator,<port'name>);
    };
};


define <scbd_declare_add_port'struct_member> "scbd_port <name>[ ]:[ ]add <type>" as {
    <name>: in interface_port of tlm_analysis of <type> using prefix=<name>_ is instance;
    <name>_write(s: <type>) is {
        if dont_use_pso then {
            var v: uvm_scbd_virtual_item;
            v = new;
            get_add_pw(<name>).generic_add_item(v,s);
        } else {
            get_add_pw(<name>).handle_transaction(s);
        };
    };

    generic_add(on_port: any_port, originator: any_struct) is also {
        if on_port == <name> {
            <name>_predict(originator.as_a(<type>));
        };
    };

    <name>_predict(originator: <type>) is {
        add_to_scbd(originator);
    };

    post_generate() is also {
        create_wrapper(TRUE,<name>);
    };
};

define <scbd_declare_match_port_group'struct_member> "scbd_port_group <port'name>[ ]:[ ]<num> match <type>[ using <method'name>]" as computed {

    result = appendf("%s !%s_group: list of in interface_port of tlm_analysis of %s;",result,<port'name>,<type>);
    var post_gen_code: string;
    post_gen_code = "post_generate() is also {";
    for i from 0 to <num>.as_a(uint) - 1 do {
        result = appendf("%s scbd_port %s_%s:match %s;",result,<port'name>,dec(i),<type>);
        result = appendf("%s %s_%s_reconstruct(originator: %s) is only { %s_group_reconstruct(originator,%s);};",result,<port'name>,dec(i),<type>,<port'name>,dec(i)); 
        post_gen_code = appendf("%s %s_group.add(%s_%s);",post_gen_code,<port'name>,<port'name>,dec(i));
    };
    if str_empty(<method'name>) then { 
        result = appendf("%s %s_group_reconstruct(originator:%s,origin_port_index: uint) is {match_in_scbd(originator);};%s};",result,<port'name>,<type>,post_gen_code);
    } else {
        result = appendf("%s %s_group_reconstruct(originator:%s,origin_port_index: uint) is {%s(originator,origin_port_index);};%s};",result,<port'name>,<type>,<method'name>,post_gen_code);
    };
};

define <scbd_declare_add_port_for_extend'struct_member> "scbd_port <port'name>[ ]:[ ]add <type> using <method'name>" as {
    scbd_port <port'name>: add <type>;
    <port'name>_predict(originator: <type>) is only {
        <method'name>(originator,<port'name>);
    };
};

define <scbd_declare_add_port_group'struct_member> "scbd_port_group <name>[ ]:[ ]<num> add <type>[ using <method'name>]" as computed{

    result = appendf("%s !%s_group: list of in interface_port of tlm_analysis of %s;",result,<name>,<type>);
    var post_gen_code: string;
    post_gen_code = "post_generate() is also {";
    for i from 0 to <num>.as_a(uint) - 1 do {
        result = appendf("%s scbd_port %s_%s:add %s;",result,<name>,dec(i),<type>);
        result = appendf("%s %s_%s_predict(originator: %s) is only { %s_group_predict(originator,%s);};",result,<name>,dec(i),<type>,<name>,dec(i)); 
        post_gen_code = appendf("%s %s_group.add(%s_%s);",post_gen_code,<name>,<name>,dec(i));
    };
    if str_empty(<method'name>) then { 
        result = appendf("%s %s_group_predict(originator:%s,origin_port_index: uint) is {add_to_scbd(originator);};%s};",result,<name>,<type>,post_gen_code);
    } else {
        result = appendf("%s %s_group_predict(originator:%s,origin_port_index: uint) is {%s(originator,origin_port_index);};%s};",result,<name>,<type>,<method'name>,post_gen_code);
    }; 

};

define <scbd_declare_port_group'struct_member> "scbd_port <port'name>[ ]\[<num>\][ ]:[ ](<PORT_KIND>match |add )<type>[ using <method'name>]" as computed {

    var method_suffix: string;
    var api_call: string;
    if <PORT_KIND> == "match " then {
        method_suffix = "reconstruct";
        api_call = "match_in_scbd";
    } else {
        method_suffix = "predict";
        api_call = "add_to_scbd";
    };

    result = appendf("%s !%s: list of in interface_port of tlm_analysis of %s;",result,<port'name>,<type>);
    var post_gen_code: string;
    post_gen_code = "post_generate() is also {";
    for i from 0 to <num>.as_a(uint) - 1 do {
        result = appendf("%s scbd_port %s_%s:%s%s;",result,<port'name>,dec(i),<PORT_KIND>,<type>);
        result = appendf("%s %s_%s_%s(originator: %s) is only { %s_%s(originator,%s);};",result,<port'name>,dec(i),method_suffix,<type>,<port'name>,method_suffix,dec(i)); 
        post_gen_code = appendf("%s %s.add(%s_%s);",post_gen_code,<port'name>,<port'name>,dec(i));
    };
    if str_empty(<method'name>) then { 
        result = appendf("%s %s_%s(originator:%s,origin_port_index: uint) is {%s(originator);};%s};",result,<port'name>,method_suffix,<type>,api_call,post_gen_code);
    } else {
        result = appendf("%s %s_%s(originator:%s,origin_port_index: uint) is {%s(originator,origin_port_index);};%s};",result,<port'name>,method_suffix,<type>,<method'name>,post_gen_code);
    };
};


struct port_set_organizer_s {
    !match_port_wrappers: list of port_wrapper_s;
    !add_port_wrappers: list of port_wrapper_s;
    !out_port : any_port;
    !port_count: uint;
    !port_process_count : uint;
    !source_count: uint;

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    prepare() is {
        source_count = match_port_wrappers.size();
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    package process_monitored_transaction(s:any_struct) is {
        if port_process_count == 0 then {
            process_transaction(s); 
        }; 
        port_process_count += 1;
        port_process_count = port_process_count == port_count? 0 : port_process_count;
    };


    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    package match_transaction(source: uvm_scbd_virtual_item,s: any_struct,report_error: bool): uvm_scbd_virtual_item is {
        for each in match_port_wrappers do {
            result = it.generic_match_item(source,s,report_error);
        };
    };

    
    //////////////////////////////////////////////////////////////////////////
    //NOTE:
    //Internal method. Future enhancements might change its signature/content
    //Do not call or extend this method
    //////////////////////////////////////////////////////////////////////////
    package process_transaction(s:any_struct) is {
        var source: uvm_scbd_virtual_item;

        source = new;

        if match_port_wrappers is not empty { 
            source = match_transaction(source,s,TRUE); 
        };

        for each in add_port_wrappers do {
            it.generic_add_item(source,s);
        }; 
    }; 
};




'>
            
