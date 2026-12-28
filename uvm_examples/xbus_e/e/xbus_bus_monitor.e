/*------------------------------------------------------------------------- 
File name   : xbus_bus_monitor.e
Title       : Bus monitor implementation
Project     : XBus UVC
Created     : 2008
Description : This file contains the bus monitor unit implementation
Notes       : The bus collector collects all activity on the bus and collects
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


// This code adds fields and methods to the transfer struct for use by the
// monitor to collect and log extra information.
extend MONITOR xbus_trans_s {

    // This method returns the string value of a byte of data or "XX" if
    // the data is invalid. It is used for writing log files.
    private log_data_byte(read : bool, d : byte, err : bool) : string is {
        if err and read {
            result = "XX";
        } else {
            result = appendf("%02x", d);
        };
    }; // log_data_byte()
    
    // This method returns a string representation of the data, wait states
    // and error condition of a transfer.
    private log_data(read : bool, data : uint, waits : uint, err : bool) : 
                                                                    string is {
        result = appendf("%s   %-6d", log_data_byte(read,data, err), waits);
        if err {
            result = append(result, "ERROR");
        } else {
            result = append(result, "OK");
        };
    }; // log_data()
    
    // This method returns a log file entry for this transfer. The first
    // line of the entry is indented with the string specified in the
    // 'leader' parameter. Subsequent lines are indented to line up with
    // the first line.
    package log_transfer(leader : string) : string is {
        // todo - get right waits.
        // for now - assume all are 1
        waits.resize(8, TRUE, 1, TRUE);
        for i from 1 to size {
            if i == 1 {
                result = appendf("%s%04x    %-5d%-6s", leader,
                                 addr, size, read_write);
            } else {
                result = appendf("%s\n%s", result, 
                                 str_pad("", str_len(leader)+19));
            };
            result = appendf("%s%s", result, 
                             log_data(read_write == READ,
                                      data[i-1], 
                                      waits[i-1], 
                                      i == error_pos_mon));
            if i == error_pos_mon {
                break;
            };
        };
    }; // log_transfer()

}; // extend MONITOR xbus_trans_s

'>



=====================================
          Monitor
=====================================

<'

extend xbus_bus_monitor_u {
    keep soft hdl_path() == "bus_monitor";
    
    // The monitored transfer is built up in this field.
    package !transfer : MONITOR xbus_trans_s;

    event transfer_started is @transfer_started_iep$;
    event transfer_ended is @transfer_ended_iep$;

    // Configure the messages going to a file
    post_generate() is also {
        message_manager.set_file_messages(log_filename, me, XBUS_FILE, MEDIUM);
        message_manager.set_message_format(me, XBUS_FILE, {log_filename}, none, TRUE);
    };
    
    // This method writes a header for use at the top of the bus log file.
    private write_log_header() is {
        // Write date and time, filename etc. along with field headings
        message(XBUS_FILE, LOW, 
                append(log_filename, ".elog - created ", date_time()));
        message(XBUS_FILE, LOW, "");
        message(XBUS_FILE, LOW,
                "    TIME    MASTER      SLAVE       ",
                "ADDRESS SIZE R/W   DATA WAITS STATUS");
        message(XBUS_FILE, LOW,
                "    ****    ******      *****      ",
                "******* **** ***   **** ***** ******");
        message(XBUS_FILE, LOW, "");
    }; // write_log_header()

    // This field is used to ensure that the log file header is not rewritten
    // if reset is reapplied during the test.
    private !log_header_written : bool; 
    
    // If this is the beginning of the test, write a file log header. The
    // log_header_written field is used to prevent the log header being
    // written again if rerun() is called.
    run() is also {
        if not log_header_written {
            write_log_header();
            log_header_written = TRUE;
        };
        message(LOW, "Bus monitor started");
        message(LOW,"*********************************************");
        start get_transactions();
    }; // run()

    !cur_transfer : xbus_simple_trans;
    
    get_transactions() @sys.any is {
        cur_transfer = new;
        while TRUE {
            // When transaction starts - get it, so we know what the slave
            // should respond to
            sync @transfer_started;  
            get_transaction_from_if$(cur_transfer);
            
            transfer = cur_transfer.convert_to_monitor_trans();
            assign_names(transfer);
            transfer_started_o$.write(transfer);

            // when transaction ends - get it again, now with its data 
            // field filled
            sync @transfer_ended;
            get_transaction_from_if$(cur_transfer);  
                        
            transfer.data = cur_transfer.data.copy();
            transfer.data.resize(transfer.size, TRUE, 0, TRUE);

            transfer_ended_o$.write(transfer);
            num_transfers += 1;
            wait cycle;
        };
    };
    
    assign_names(transfer : xbus_trans_s) is {
        transfer.master_name = get_enclosing_unit(xbus_env_u).masters[transfer.master_id].agent_name;
        transfer.slave_name = get_enclosing_unit(xbus_env_u).slaves[transfer.slave_id].agent_name;
    };

    
    // This method returns the current status of the bus monitor.
    show_status() is {
        message(LOW, "Bus monitor detected ", dec(num_transfers), 
                " transfers");
    }; // show_status()
    
    // This method determines which slave is responsible for this address.
    find_slave_of_addr(addr : xbus_addr_t) : xbus_agent_name_t is {
        for each (config) in slave_configs {
            if config.in_range(addr) {
                result = config.slave.agent_name;
                break;
            };
        };
        
    };
}; // extend xbus_bus_monitor_u

'>


 