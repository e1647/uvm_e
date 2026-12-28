/*------------------------------------------------------------------------- 
File name   : xcore_xserial_config.e
Title       : XSerial UVC configuration
Project     : Xcore UVC
Created     : 2008
Description : Configures XSerial UVC for the XCore
Notes       : 
--------------------------------------------------------------------------- 
Copyright (c) 2015 Cadence Design Systems,Inc.All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME

-------------------------------------------------------------------------*/ 

<'

package cdn_xcore;

extend xserial_env_name_t   : [XCORE_XSERIAL];


extend xserial_env_u {
    keep soft name == XCORE_XSERIAL;
};

'>
   
   
   Configurate the XSerial UVC
   
   Using soft constraints, so can be overwritten in the SVE

   
<'


extend XCORE_XSERIAL xserial_agent_u {
    keep soft tx_clock_period == 20 ns;
    
    when has_tx_path xserial_agent_u {
        keep soft tx_monitor.log_filename == "XCORE_XSERIAL_TX";        
    };
     when has_rx_path xserial_agent_u {
        keep soft rx_monitor.log_filename == "XCORE_XSERIAL_RX";        
     };
     
    
}; 


extend xserial_agent_u {
    -- Do not check the frames sent by the UVC agent
    keep soft check_tx_protocol == FALSE;
    
    keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_rx_reverse_monitor_if.hdl_path()=="xserial_rx_monitor_if.set_reverse_monitor";
    keep me.as_a(has_rx_path has_tx_path  xserial_agent_u).set_tx_reverse_monitor_if.hdl_path()=="xserial_tx_monitor_if.set_reverse_monitor";
    
    keep me.as_a(ACTIVE has_tx_path xserial_agent_u).tx_bfm.hdl_path()=="xserial_bfm_if";
    keep me.as_a(has_tx_path xserial_agent_u).tx_monitor.hdl_path()=="xserial_tx_monitor_if";
    keep me.as_a(has_rx_path xserial_agent_u).rx_monitor.hdl_path()=="xserial_rx_monitor_if";
    
}; -- extend xserial_agent_u

'>
