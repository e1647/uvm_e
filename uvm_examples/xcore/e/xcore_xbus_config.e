/*------------------------------------------------------------------------- 
File name   : xcore_xbus_config.e
Title       : XSerial UVC configuration
Project     : Xcore UVC
Created     : 2015
Description : Configures XBus UVC for testing Xcore
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.
  All rights reserved worldwide.
-------------------------------------------------------------------------*/ 

<'

package cdn_xcore;

extend xbus_bus_name_t   : [XCORE_XBUS];
extend xbus_agent_name_t : [XCORE_XBUS_AGENT];
  
'>

   
   
   Configurate the XBus UVC
   
   Using soft constraints, so can be overwritten in the SVE
   
<'

extend xbus_env_u {
	
	-- Define the XBus agents that build the environment
	-- Default verification environment:
	--   One UVC active master
	--   One passive slave (== DUT)
	--   One UVC arbiter
	keep soft active_master_names  == {XCORE_XBUS_AGENT};
	keep soft passive_master_names == {};
	keep soft active_slave_names   == {};
	keep soft passive_slave_names  == {XCORE_XBUS_AGENT };
	keep soft arbiter is a 
	XCORE_XBUS_AGENT ACTIVE ARBITER xbus_agent_u;
    
	keep soft has_checks == TRUE;
    
	keep soft bus_monitor.log_filename == "XCORE_XBUS";
	keep soft active_masters[0].agent_monitor.log_filename == 
	"XCORE_XBUS_MASTER";
	keep soft passive_slaves[0].agent_monitor.log_filename == 
	"XCORE_XBUS_SLAVE";

	keep for each in active_masters {
		it.bfm.hdl_path() == append("master_bfm", dec(index));
	};
	keep for each in active_slaves {
		it.bfm.hdl_path() == append("slave_bfm", dec(index));
	};
                                
}; --
method_type return_base_address_if( base_address:uint) @sys.any;
extend xcore_monitor_u {
	
    return_base_address_if : out method_port of return_base_address_if is instance;
    keep bind(return_base_address_if, external);
    keep soft return_base_address_if.hdl_path() == "xcore_monitor_if.return_base_address";
    
    -- As reset is deasserted, sample the base_address from the HDL. 
    on reset_deassert {    	
        var new_min_addr := base_address + 0x0000;
        var new_max_addr := base_address + 0x00ff;
        uvm_configure 1 get_enclosing_unit(xcore_env_u).xbus_evc
          {slave_name;  min_addr; max_addr} 
          {xbus_agent_name_t'XCORE_XBUS_AGENT; new_min_addr; new_max_addr};
    };
    
    run() is also {
        start return_base_address_if$(base_address);
    };
};
'>
   
