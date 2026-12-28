## UVC MSI mode checksum: 2927221260
// ----------------------------------------------------------------------------
// File name   :  uvm_scbd_msg_config.e
// 
// Title       :  SCBD SDM config
// 
// Project     :  uvm scbd
// 
// Created     :  2011
// 
// Description : configuration of the scoreboard structured messages
// 
// Notes       :
// ----------------------------------------------------------------------------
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
// ----------------------------------------------------------------------------
<'
package uvm_scbd;
extend uvm_scoreboard {
   
    //
    // SDM attributes
    //
   
    connect_pointers() is also {
        var tr_cfg : recording_config = new;
        
       
        tr_cfg.register_callback_attribute("any_struct", "add_port_name");
        tr_cfg.register_callback_attribute("any_struct", "match_port_name");
        tr_cfg.register_callback_attribute("any_struct", "stream_id");
        
        
        // Match port known at end of transaction
        tr_cfg.set_attribute_sampling("any_struct", "match_port_name",
                                      {ENDED});
        
          
        // 
        // Set Overlap to TRUE - Scoreboard is usually pipelined
        // 
        tr_cfg.register_fiber_mapping("Pending item", "Pending item", TRUE);
        tr_cfg.register_fiber_mapping("Pending predicted item", 
                                      "Pending predicted item", TRUE);
 
        assign_recording_config(tr_cfg);
    };
    
    tr_get_attribute_value(inst: any_struct, 
                           name: string): string is {
        result = append("na");
    };    
    
    tr_get_attribute_value(inst: any_struct, 
                           name: string): string is also {
        
        // 
        //  Handle attributes of "pending items" messages
        //  - items passed to the add port
        
        var cur_item := all_items.first(.originator == inst);

        if cur_item != NULL {
            if name == "add_port_name" {
                result = append(cur_item.add_port_name);
            };
            if name == "match_port_name" {
                if current_match_item == NULL then{
                    result = append("Unknown");
                } else {
                    result = append(current_match_item.match_port_name);
                };
            };
            if name == "stream_id" and
              cur_item.stream_id != UNDEF then {
                result = str_hex(cur_item.stream_id);
            };
            
            
        };
        
        
        // 
        //  Handle attributes of "pending predicted items" messages
        //  - items converted after passed to the add port
        
        if inst is a uvm_scbd_add_item (ai) {
            var cur_item_o := all_items.first(.originator == ai.originator);

            if cur_item_o != NULL {
                if name == "add_port_name" {
                    result = append(cur_item_o.add_port_name);
                };
                if name == "match_port_name" {
                    if current_match_item == NULL then{
                        result = append("Unknown");
                    } else {
                        result = append(current_match_item.match_port_name);
                    };
                };
                if name == "stream_id" and
                  cur_item_o.stream_id != UNDEF then {
                    result = str_hex(cur_item_o.stream_id);
                };
                

            };
        };
        
        // 
        //  Handle attributes of "matching items" messages
        //  - items passed to the match port
        
        if current_match_item != NULL and
          inst == current_match_item.originator then {
            if name == "add_port_name" {
                //TBD: unknonw when start, known when end!
                result = append("Unknown");
            };
            if name == "match_port_name" {
                result = append(current_match_item.match_port_name);
            };
            if name == "stream_id" and
              current_match_item.stream_id != UNDEF then {
                result = str_hex(current_match_item.stream_id);
            };
             
        };
    };
};



#ifdef SPECMAN_VERSION_12_20_OR_LATER {
define <uvm_scbd_trace'command> "trace scbd[ -scbd[s][ ]=[ ]<exp>[ ]][ (<TRN>trans)][ (<STATUS>on|off)]" as computed {
    for each uvm_scoreboard starting from sys {
        if <exp> == "all" or <exp> == ""  or <exp> == it.e_path() {
            if <TRN> == "trans" {
                // transaction 
                if <STATUS>=="off" {
                    message_manager.set_transaction_messages_off(it, UVM_SCBD);
                } else {
                    message_manager.set_transaction_messages(it, UVM_SCBD, HIGH);
                };
            } else {
                // screen
                if <STATUS>=="off" {
                    message_manager.set_screen_messages_off(it, UVM_SCBD);
                } else {
                    message_manager.set_screen_messages(it, UVM_SCBD, HIGH);
                };
            };
        };
    };
};
define <uvm_scbd_trace_msg'command> "trace scbd[ -scbd[s][ ]=[ ]<exp>[ ]][ (<TRN>trans)] (<VERB>FULL|HIGH|MEDIUM|LOW|NONE)" as computed {
    for each uvm_scoreboard starting from sys {
        if <exp> == "all" or <exp> == ""  or <exp> == it.e_path() {
            var scbd_inst : string;
            scbd_inst =  it.e_path();
            if <TRN> == "trans" {
                // transaction 
                return append("message_manager.set_transaction_messages(", scbd_inst, ", UVM_SCBD, ", <VERB>, ");");
            } else {
                // screen
                return append("message_manager.set_screen_messages(", scbd_inst," , UVM_SCBD, ", <VERB>, ");");
            };
        };
    };   
};
} #else {
define <uvm_scbd_trace'command> "trace scbd[ -scbd[s][ ]=[ ]<exp>[ ]][ (<TRN>trans)][ (<STATUS>on|off)]" as computed {
    var loggers : list of message_logger;
    for each uvm_scoreboard starting from sys {
        if <exp> == "all" or <exp> == ""  or <exp> == it.e_path() {
            loggers.add(it.logger);
        };
    };
    for each in loggers {
        it.allocate_tags({UVM_SCBD});
        it.set_actions(<STATUS>!="off"?HIGH:NONE,{UVM_SCBD},"*","...",replace);
        it.set_trans(<TRN> == "trans"? on : off);
    };
};
};


  
'>
