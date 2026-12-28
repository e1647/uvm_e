/*-------------------------------------------------------------------------  
File name   : clock_agent.e
Title       : Clock
Project     : XBus UVC
Created     : 2015
Description : Implementaiton of the clock_agent - an interface between the UVC to the 
            : clock_and_reset_interface SystemVerilog Interface
            :
            : Porviding this API to the verificaiton components:
            :
            :   count_clocks_i  : in method_port of count_clock 
            :      Count ( - wait) number of clock cycles
            :   reset_i        : in method_port of reset 
            :      Start reset of the device
            : (tbd) start_clock : in method_port of start_clock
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

// Getting request to count clocks
method_type count_clocks(count : int) @sys.any;

// Passing requests & configuration to the Interface
method_type start_clock(clock_period  : int) @sys.any;
method_type reset_device(reset_length : int) @sys.any;

// Getting info from the Interface
method_type get_current_cycle_count(cycles_counted : *int) @sys.any;


struct clock_count_request {
    count   : int;
    event expired;
};

unit clock_agent {
    keep soft hdl_path() == "clock_and_reset";
    keep agent() == "NCSV";     
    
    // API to UVC/s 
    // note: the count_clocks_i can be only bounded (using bind), not using connect()
    count_clocks_i  : in method_port of count_clocks is instance;
    reset_i         : in method_port of reset_device is instance;
    
    // Interfacing to the SV Interface 
    start_clock_o : out method_port of start_clock is instance;
     keep bind(start_clock_o, external);
     keep soft start_clock_o.hdl_path() == "start_clock";
    
    count_clocks_o : out method_port of count_clocks is instance;
     keep bind(count_clocks_o, external);
     keep soft count_clocks_o.hdl_path() == "count_clocks";
    
    reset_device_o : out method_port of start_clock is instance;
     keep bind(reset_device_o, external);
     keep soft reset_device_o.hdl_path() == "reset_device";
     
    get_current_cycle_count_p : out method_port of get_current_cycle_count is instance;
     keep bind(get_current_cycle_count_p, external);
     keep soft get_current_cycle_count_p.hdl_path() == "get_current_cycle_count";

    clock_count_expired_i : in event_port is instance;
     keep bind (clock_count_expired_i, external);
     keep soft clock_count_expired_i.hdl_path() == "clock_count_expired";
    
    event clock_expired is @clock_count_expired_i$; 
    
    
    
    // reset()
    //
    !during_reset : bool;
      
    reset_i(delay : int) @sys.any is {
        if not during_reset {
            // no concurent entrance to the reset task
            during_reset = TRUE;
            reset_device_o$( delay);
            during_reset = FALSE;            
        };
    };
    
    
    // Clock count
    //

    pass_request_to_if(count : int) @sys.any is {
        count_clocks_o$(count);
    };
    
    
    // Clock count implementation
    //
    // See the file header for expain of the mechanism implemented here
    //
    
      
    
    //
    // maintaining queue of clock-count requests sent to the clock interface
    //
    !count_clocks_request_queue : list of clock_count_request;
    !tmp_queue                  : list of clock_count_request;
    !queue_locked               : bool;
       
    insert_in_queue(item : clock_count_request ) is {
        var total_clock_cycles_to_count := 0;
        var inserted : bool = FALSE;          
        
        for each (qi) in count_clocks_request_queue {
                  
            if (item.count > total_clock_cycles_to_count and 
                item.count < 
                total_clock_cycles_to_count + qi.count) {
                        
                // subtract total count before this item, 
                // insert item and subtract inserted count from next
                item.count -= total_clock_cycles_to_count;
                count_clocks_request_queue.insert(index, item);
                count_clocks_request_queue[index+1].count -=
                  item.count;
                inserted = TRUE;
                break;
            } else {
                total_clock_cycles_to_count += qi.count;
            };
        }; // for each
        if not inserted {
            item.count -= total_clock_cycles_to_count;
            count_clocks_request_queue.add(item);
        };
    }; // insert_in_queue()
    
    
    // handle_queue_requests
    //
    // Goes over the tmp_queue - clock-count requets added in last cycle - 
    // and add to the count_clocks_request_queue in the right location.
    // call the interface count_clock, if required
    //
    handle_queue_requests() @sys.any is {

        sync @sys.tick_end;
        
        // No parallel calls to task in same cycle, only one thread can run
        if queue_locked {return};
        queue_locked = TRUE;
        
        var item : clock_count_request;
        
        // update how long we have to wait for next "clock expire"
        var current_cycle_count : int;
        get_current_cycle_count_p$(current_cycle_count);
         
        if count_clocks_request_queue is not empty {
            count_clocks_request_queue[0].count = current_cycle_count;
        };
        
        while tmp_queue is not empty {
            item = tmp_queue.pop();
                   
            if count_clocks_request_queue is empty {
                count_clocks_request_queue.add(item);
                continue;
            };
           
            if (item.count < current_cycle_count) {
                // new delay is less than what current value - 
                //     update the interface with new (smaller) delay 
                //     put the new item first in queue
                
                count_clocks_request_queue.add0(item);
                count_clocks_request_queue[1].count = 
                  current_cycle_count - item.count;
                continue;
            };
          if (item.count == current_cycle_count) {
                // insert redundant count first in queue
                count_clocks_request_queue.add0(item);
                count_clocks_request_queue[1].count = 0;
                
                continue;
            };
        
            // we reached here - insert the new request to right location in the queue
            insert_in_queue(item);
        }; //  while tmp_queue is not empty
        
        if current_cycle_count == 0 and count_clocks_request_queue is not empty {
            pass_request_to_if( count_clocks_request_queue[0].count);
        };
        queue_locked = FALSE;
    };  // handle_queue_requests
    
   
    
    on clock_expired {
        start handle_count_ended();
    };
    
    
    // handle_count_ended()
    //
    // when the clock_cycle_count_reached event arrives pop the response off the
    // count_clocks_request_queue queue that the timer was counting for and set the
    // counter for the next item in the queue
    handle_count_ended() @sys.any is {
    
        if count_clocks_request_queue is empty {
            // no one is waiting
            return;
        };
        
        var counter := 0;
        
        message(HIGH, "Delay expired! ");
        var waiting_item := count_clocks_request_queue.pop0();
            
        emit waiting_item.expired;
        // if there are items with "0" - remove them as well
        for each (qi) in count_clocks_request_queue {
            if qi.count == 0 {
                counter += 1;
            } else {
                break;
            };
        };
        for i from 0 to counter-1 {
            waiting_item = count_clocks_request_queue.pop0();
            emit waiting_item.expired;
        };
        counter = 0;
        
        if count_clocks_request_queue is not empty {             
            count_clocks_o$(count_clocks_request_queue[0].count);
        };
            
    }; // handle_count_ended
    
    
    
    count_clocks_i(count : int) @sys.any is {
        var item := new clock_count_request with {
            .count = count;
        };
        tmp_queue.add(item);
        start handle_queue_requests();
        wait @item.expired;
    };

    
      
};
'>
