/*-------------------------------------------------------------------------  
File name   : xbus_bus_monitor_h.e
Title       : Bus monitor declaration
Project     : XBus UVC
Created     : 2008
Description : This file declares the bus monitor unit.
///Notes       : The bus collector collects all activity on the bus and collects
            : information on each transfer that occurs.
            : It passes the collected info, after basic processing, to the
            : monitor.
            : The monitor performs higher level process, coverage and checks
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
'>




<'

// Define the sub-type of the transfer struct that is used for
// collecting monitor information.
extend xbus_trans_kind_t : [MONITOR];
extend MONITOR xbus_trans_s {

    // This field is used by the monitor to collect the actual number of waits
    // states for each byte of the transfer.
    !waits : list of uint;
    
    // This field is used by the monitor to log the position of any error.
    // A 0 value means no error occurred.
    !error_pos_mon : uint;

}; // extend MONITOR xbus_trans_s


extend message_tag: [XBUS_FILE];

// Method to be used to call the Interface
method_type get_transaction_from_if(trans : *xbus_simple_trans ) @sys.any;

// This unit is the Bus Monitor. The Bus Monitor gets the information from 
// the Interface, performs coverage and checks, and export information to
// other components via ports.
unit xbus_bus_monitor_u like uvm_monitor {
    
    // This field holds the abstraction level:
    // UVM_SIGNAL, UVM_TLM, UVM_ACCEL, UVM_SIGNAL_SC
    abstraction_level : uvm_abstraction_level_t;
      keep soft abstraction_level == UVM_SIGNAL;
    
    // Belong to the XBUS_TF TestFlow domain
    tf_testflow_unit;
    keep soft tf_domain == XBUS_TF;
    event tf_phase_clock is only @sys.any;
    
    // This field holds the logical name of the bus containing this bus
    // monitor. This field is automatically constrained by the UVC and should
    // not be constrained by the user.
    bus_name : xbus_bus_name_t;
    
    
    // Getting Reset information from the Interface
    // Now we connect to the monitor Interface event, can also connect to the 
    // clock-and-reset Interface
    reset_ended_iep : in event_port is instance;
      keep bind (reset_ended_iep, external);
      keep reset_ended_iep.hdl_path() == "reset_ended";
    
    event reset_ended is @reset_ended_iep$;
    
    tf_reset()@tf_phase_clock is also {
        wait @reset_ended;
    };
    
    
    // This is a list of pointers to the slave configuration units.
    slave_configs : list of xbus_slave_config_u;
    
    // If this field is TRUE then the bus monitor performs protocol checking.
    // This field is normally controlled by the main field of the same
    // name in the env, but the user can override this for the bus monitor.
    has_checks : bool;

    // If this field is not "" then the bus monitor writes a log file of that
    // name (with a ".elog" extension). By default, the filename is "xbus.elog".
    log_filename : string;
        keep soft log_filename == "xbus";
    
    // This field is used to count the total number of transfers monitored
    // during the test.
    !num_transfers : uint;

    
    started_write(new_transfer : MONITOR xbus_trans_s ) is {};
    ended_write(new_transfer : MONITOR xbus_trans_s ) is {};

    // Inform others upon start and end of transfer
    transfer_started_o : out interface_port of tlm_analysis of
                                          MONITOR xbus_trans_s 
                                          is instance;
        keep bind (transfer_started_o, empty);
    transfer_ended_o : out interface_port of tlm_analysis of
                                          MONITOR xbus_trans_s 
                                          is instance;
        keep bind (transfer_ended_o, empty);

    
    
    // Interface to my Verilog Interface
    transfer_started_iep : in event_port is instance;
      keep bind(transfer_started_iep, external);
      keep transfer_started_iep.hdl_path() == "data_start";
      
    transfer_ended_iep : in event_port is instance;
      keep bind(transfer_ended_iep, external);
      keep transfer_ended_iep.hdl_path() == "transfer_end"; 

    get_transaction_from_if : out method_port of get_transaction_from_if is instance;
      keep bind(get_transaction_from_if, external);
      keep soft get_transaction_from_if.hdl_path() == "get_cur_transfer";

    
}; // unit xbus_bus_monitor_u



extend  xbus_simple_trans {
    convert_to_monitor_trans() : MONITOR xbus_trans_s is {
        result = new with {
            .addr = address.as_a(xbus_addr_t);
            .size = size;      
            .read_write = read_write.as_a(xbus_read_write_t);
            .master_id = master_id;
            .slave_id = slave_id;
        };
    };
};

'>




















