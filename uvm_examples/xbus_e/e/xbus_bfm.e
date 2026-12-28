/*-------------------------------------------------------------------------  
File name   : xbus_bfm.e
Title       : BFM unit declaration and implemenentation
Project     : XBus UVC
Created     : 2008
Description : This file is the declaration and implementation of the BFM unit.
Notes       : 
--------------------------------------------------------------------------- 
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
-------------------------------------------------------------------------*/ 

<'

package cdn_xbus;

// Method to be used to call the Interface

method_type get_all_requesters_if( masters_req :list of int) @sys.any;
method_type handle_arbitration_if(num_id :int ) @sys.any;
//method_type drive_transfer_to_if() @sys.any;
method_type arbitration_scheme_if(arbitration_scheme : int) @sys.any;


// Interface to the (Verilog) Interface
method_type drive_transaction_to_if(trans : xbus_simple_trans ) @sys.any;
method_type drive_response_to_if(resp : xbus_simple_resp ) @sys.any;

// This unit is the generic BFM and is used as the base type for all
// BFMs (for masters, slaves and arbiters).
unit xbus_bfm_u like uvm_bfm {

    // This field specifies whether this is a MASTER, SLAVE or ARBITER BFM?
    const kind : xbus_agent_kind_t;

    // declare the unit as testflow unit.
    tf_testflow_unit;
    keep soft tf_domain == XBUS_TF;

    // This field holds the abstraction level:
    // UVM_SIGNAL, UVM_TLM, UVM_ACCEL, UVM_SIGNAL_SC
    abstraction_level : uvm_abstraction_level_t;
      keep soft abstraction_level == UVM_SIGNAL;

    // This field is a pointer to the bus monitor. Note that this field is set
    // procedurally using connect_pointers().
    !agent_monitor : xbus_agent_monitor_u;

   

    // This field is a pointer to the synchronizer.
////    synch : xbus_synchronizer_u;
    
    // This field is a pointer to the bus signal map.
    ////smp : xbus_signal_map_u;

    !cur_transfer : xbus_trans_s;

    // Connect these ports, if want to get information when transfers start/end on the bus
    transfer_started_i : in interface_port of tlm_analysis of
                                          MONITOR xbus_trans_s 
                                          using prefix=started_
                                          is instance;
    keep bind (transfer_started_i, empty);
    started_write(new_transfer : MONITOR xbus_trans_s ) is {};
    
    transfer_ended_i : in interface_port of tlm_analysis of
                                          MONITOR xbus_trans_s 
                                          using prefix=ended_
                                          is instance;
    keep bind (transfer_ended_i, empty);
       
    // When getting updated transfer from the monitor - update the local transfer 
    ended_write(new_transfer : MONITOR xbus_trans_s ) is {
        cur_transfer.data = new_transfer.data.copy();
    };


}; // unit xbus_bfm_u



extend MASTER xbus_bfm_u {

    // This field is a pointer to the sequence driver in the master agent.
    driver: xbus_master_driver_u;
    event tf_phase_clock is only @sys.any;

}; // extend MASTER xbus_bfm_u



extend SLAVE xbus_bfm_u {

    // This field is a pointer to the sequence driver in the slave agent.
    driver: xbus_slave_driver_u;
    event tf_phase_clock is only @sys.any;

}; // extend SLAVE xbus_bfm_u



extend ARBITER xbus_bfm_u {

    // This field is a pointer to the sequence driver in the arbiter agent.
    driver: xbus_arbiter_driver_u;
    event tf_phase_clock is only @sys.any;

}; // extend ARBITER xbus_bfm_u

'>



