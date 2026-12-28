/*------------------------------------------------------------------------- 
File name   : xbus_config.e
Title       : XBus UVC example configuration file
Project     : XBus UVC
Created     : 2008
Description : This file provides XBus UVC configuration that is common to
            : all test cases.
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

-- Import the XBus UVC
import xbus_e/e/xbus_top;

-- Create a logical name for the UVC instance. 
extend xbus_bus_name_t : [XBUS];

-- Instantiate the UVC under sys.
extend sys {
    xbus_evc    : XBUS xbus_env_u is instance;
    clock_agent : clock_agent is instance;
        keep soft clock_agent.hdl_path() == "xbus_evc_demo.clock_and_reset";

    keep bind(xbus_evc.reset_after_delay, clock_agent.reset_i);
    keep bind(xbus_evc.count_clocks,  clock_agent.count_clocks_i);
};

-- Create a logical name for each agent in the bus (including both ACTIVE and
-- PASSIVE agents).

extend xbus_agent_name_t : [MASTER_0, 
                            MASTER_1, 
                            SLAVE_0, 
                            SLAVE_1, 
                            ARB_0];

-- Instantiate the agents under the UVC instance
extend XBUS xbus_env_u {
    keep hdl_path()     == "xbus_evc_demo";

    keep passive_master_names == {};
     keep active_master_names    == {MASTER_0; MASTER_1};
    keep passive_slave_names  == {};
    keep active_slave_names     == {SLAVE_0; SLAVE_1};

    keep for each in active_masters {
        it.bfm.hdl_path() == append("master_bfm", dec(index));
    };
    keep for each in active_slaves {
        it.bfm.hdl_path() == append("slave_bfm", dec(index));
    };

    // The DUT is an arbiter, so the VE agent is PASSIVE
    keep arbiter is a ARB_0 ACTIVE ARBITER xbus_agent_u;
    
    -- This instance of the UVC has a protocol checker
    keep has_checks == TRUE;
         
};


'>

<'


-- Configure SLAVE_0
extend XBUS SLAVE_0 xbus_slave_config_u {
    -- This slave responds to address in the range [0x0000..0x7fff] inclusive
    keep params.min_addr == 0x0000;
    keep params.max_addr == 0x7fff;
};

-- Configure SLAVE_1
extend XBUS SLAVE_1 xbus_slave_config_u {
    -- This slave responds to address in the range [0x8000..0xffff] inclusive
    keep params.min_addr == 0x8000;
    keep params.max_addr == 0xffff;
};

-- Turn on logging for all agents and for whole bus. Use agent and env names
-- for log filenames.
extend xbus_bus_monitor_u {
    keep log_filename == append(bus_name);
};
extend xbus_agent_monitor_u {
    keep log_filename == append(agent_name);
};

extend sys {
    setup() is also {
        set_config(print, radix, hex);
        specman("set check WARNING");
        specman("trace objection");
    };
    init() is also {
        // Use a performance enhancement feature
        set_config(simulation, enable_ports_unification, TRUE);   
    };
};

extend MAIN xbus_master_sequence {
    keep soft prevent_test_done;
};

extend MASTER_0 MAIN xbus_master_sequence {
    keep soft count == 0;
};

extend MASTER_1 MAIN xbus_master_sequence {
   keep soft count == 0;
};
'>


<'
extend sys {
    all_objections_dropped(kind : objection_kind) is also {
       if kind == TEST_DONE then {
           out("  =================== ALL DROPPED =================== ");
       }; 
    };     
 }; 
'>
