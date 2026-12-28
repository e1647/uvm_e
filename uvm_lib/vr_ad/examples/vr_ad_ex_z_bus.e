     z_bus_env.e - Defines the z_bus_env unit, and z_bus_sequence
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2008-2010 Cadence Design Systems, Inc.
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

o The z_bus_op:

<'
struct ex_z_bus_op like any_sequence_item {
    kind: [READ, WRITE, OTHER];
    address: int;
    color: [RED, GREEN, WHITE];  
    
    get_data() : string is {
        return "";
    };
    
    when WRITE ex_z_bus_op {
	data: int;  -- Sent data
        get_data() :string is only {
            return append("data is: ",data,"\n");
        };
        
    };
    when READ ex_z_bus_op {
	!data: int;  -- Returned data
    };
    
    
    print_z_bus_op(): string is {
        var op_type : string;
        var op_color : string;
    
        case kind  {
            READ  : { op_type = "READ";};
            WRITE : { op_type = "WRITE";};
            OTHER : { op_type = "OTHER";};
        };
        
        case color  {
            RED   : { op_color = "RED" };
            GREEN : { op_color = "GREEN" };
            WHITE : { op_color = "WHITE" };
        };
       
        return append("----- z_bus operation ----\n",
            "operation type: ",op_type,"\n",        
            "color is: ",op_color,"\n",
            get_data(),"-------------------------------------------");
    };
};
'>



o The BFM:

<'
extend message_tag:[EX_Z_BUS_FILE];
unit ex_z_bus_bfm {

    event c_clock is cycle @sys.any;  

    -- A method which performs the z_bus_op - interacting with DUT
    perform_op(op: ex_z_bus_op) @c_clock is {
        messagef(EX_Z_BUS_FILE,MEDIUM,"%s\n",op.print_z_bus_op());
	-- Do write
        if op is a WRITE ex_z_bus_op (w) then {
            messagef(HIGH,"Writing to address %s data %s with color %s\n",
                     w.address,w.data,w.color);
            'operation' = 1;
	    'address' = w.address;
	    'data' = w.data;
	    'color' = w.color;
	    wait cycle;

        -- Do read
	} else if op is a READ ex_z_bus_op (r) then {
	    'operation' = 2;
	    'address' = r.address;
	    'color' = r.color;
	    wait cycle;
	    r.data = 'data';
            messagef(HIGH,"Reading from address %s data %s with color %s\n",
                r.address,r.data,r.color);
            
	-- Do OTHER - unsupported 
        } else {
            message(NONE,"Got request to OTHER operation ");
            'operation' = 3;
	    wait cycle;
	};

       'operation' = 0;
	wait cycle;
    };
};
'>


o The enclosing Z bus environment:

<'
unit ex_z_bus_env like any_env {
    bfm: ex_z_bus_bfm is instance;
        keep bfm.hdl_path() == "Z_BUS";
    -- One can also instantiate here a C bus monitor unit, etc..
    
    logger : message_logger is instance;
    file_logger : message_logger is instance;
    
    keep soft file_logger.to_screen == FALSE;
    keep soft file_logger.to_file == "z_bus";
};
'>


o Defining z_bus_sequence and hooking it up:

<'
-- Define z_bus_sequence, z_bus_sequence_kind and z_bus_driver
sequence ex_z_bus_sequence using item=ex_z_bus_op, created_driver=ex_z_bus_driver;

-- Extend the base type with essential fields
extend ex_z_bus_sequence {
    !op: ex_z_bus_op;
};

-- Hook up the driver in push mode
extend ex_z_bus_driver {
    !z_bus_env: ex_z_bus_env;  
 
    keep bfm_interaction_mode == PUSH_MODE;
    
    event clock is only cycle @z_bus_env.bfm.c_clock;

    send_to_bfm(item1: ex_z_bus_op) @clock is only {
        z_bus_env.bfm.perform_op(item1);
    };
};

-- Instantiate a driver in the Z_BUS env
extend ex_z_bus_env {
    driver: ex_z_bus_driver is instance;
    
    connect_pointers() is also {
        driver.z_bus_env = me;
    };
};
'>


o Defining read and write operations:

<'
extend ex_z_bus_sequence {

    !write_op: WRITE ex_z_bus_op;
    !read_op: READ ex_z_bus_op;

    -- Do a z_bus write
    write(address: int, data: int) @driver.clock is {
        message(MEDIUM,"started a WRITE transaction ");
	do write_op keeping {.address == address; .data == data};
        message(MEDIUM,"finished a WRITE sequence ");
        
        
    };

    -- Do a z_bus read
    read(address: int): int @driver.clock is {
        message(MEDIUM,"started a READ transaction ");
	do read_op keeping {.address == address};
        message(MEDIUM,"finished a READ transaction ");
        
	return read_op.data;
	   -- ## Note: Does not work well with two reads in same cycle
	   -- in the same sequence.
    };
};

extend ex_z_bus_env {
    evc_name : string;
    
      keep soft evc_name == "Z_BUS";
    
    short_name(): string is only {
        return append(evc_name);
    };
    
    short_name_style(): vt_style is only {return DARK_CYAN};

};

-- End of test
extend MAIN ex_z_bus_sequence {
   pre_body() @sys.any is first {
       driver.raise_objection(TEST_DONE);
   };
   
   post_body() @sys.any is also {
      wait [20] * cycle @driver.clock;
      driver.drop_objection(TEST_DONE);
   };
};



'>

