## UVC MSI mode checksum: 3503411130
/*-------------------------------------------------------------------------  
File name   : uvm_flow_types.e                               
Title       : UVM Flow
Project     : UVM e
Created     : 2016
Description : 
            :
Notes       :   
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2016 Cadence Design Systems, Inc.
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

  
  Hub
  ===
  
<'
package uvm_flow;

import uvm_e/e/uvm_e_top;

type uvm_flow_direction : [UVM_HUB_IS_PRODUCER, UVM_HUB_IS_CONSUMER];
unit uvm_flow_base_item_hub {};


// Each item_hub handles one data type
// the interface_port shall be connected to a provider, and to consumer/s

template unit uvm_flow_item_hub of (<item'type>:struct) like uvm_flow_base_item_hub {
    data_ended :  interface_port of tlm_analysis of <item'type> is instance;
};



// Each uvm_flow_hub contains item_hub/s (each handling one data item) + some event ports

unit uvm_flow_hub {
    reset_ep : inout event_port is instance;
    
    power_down_ep : inout event_port is instance;
};
'>


 Checker
 =======

<'
type uvm_flow_end_reason_t : [NORMAL, ABORTED, POWER_DOWN, RESET];

unit uvm_flow_checker {
    tf_testflow_unit;
    event tf_phase_clock is only @sys.any;

    
    
    // status
    //
    flow_end_reason : uvm_flow_end_reason_t;

    // flags
    //
    // if TRUE, <item>_ended emitted automatically, when ports are written
    automatic_events : bool;
       keep soft automatic_events == TRUE;

    // events and related ports
    //
    
    // to be emitted by the user, as applicable. according to flow protocol
    event flow_started;
    event flow_ended;
    
    
    // to be emitted by user
    //   todo - add abortion reasons
    event flow_aborted;
    
    // to be connected to monitors.
    // either by connecting the checker to the relevant hub,
    // or connect the port directly to required port
    
    reset_ep : in event_port is instance;
    event reset is @reset_ep$;
  
    power_down_ep : in event_port is instance;
    event power_down is @power_down_ep$;
    
 
};

'>
