/*-------------------------------------------------------------------------  
File name   : xbus_port_config.e
Title       : Deault binding of ports. Used in RTL
Project     : XBus UVC
Created     : March 2008
Description : This file binds the signal ports to external, and default 
            : signal names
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

  
  File not used
  
<'
package cdn_xbus;



// @@@@ also handle the clock - e should be transaction level
//  //(delet this) extend xbus_synchronizer_u {
//    keep  bind(sig_clock, external);
//    keep  bind(sig_reset, external);
//};


'>

  Default signal names

By default - assume the signals are in the xbus_if, the interface

<'
//   //(delet this) extend xbus_synchronizer_u {
//    keep soft hdl_path() == "dut_if";
//    keep soft sig_clock.hdl_path() == "sig_clock";
//    keep soft sig_reset.hdl_path() == "sig_reset";
//};
//   //(delet this) extend xbus_signal_map_u {
//    keep soft hdl_path() == "dut_if";
//
//};


'>
