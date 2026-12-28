~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_xcore_test.e

Title       : Registers + XCORE, test example. 

Created     : 2003

Description : Test example of activating the XCORE. It programs the xcore to
              send data through the xserial port by writing into its registers.

Notes       :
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

 
<'

import xcore/main_sve/main_sve_config;

// Test: Turn off all MAIN sequences except for the register sequence
extend MAIN xbus_master_sequence {
   keep count == 0;
}; 
extend MAIN xserial_sequence {
   keep count == 0;
}; 
extend MAIN xcore_combined_sequence {
   keep count == 0;
};


// MAIN sequence
extend MAIN vr_ad_sequence {
   !xcore_xbus_write : XCORE_XBUS_WRITE vr_ad_sequence;
   keep prevent_test_done == TRUE;
      
   body() @driver.clock is only {
       out("LALALAL");
       var xcore1_reg_file : vr_ad_reg_file;
       var xcore2_reg_file : vr_ad_reg_file;
       // xcore1_reg_file, xcore2_reg_file are references to the 
       // register file instances in the e model
       xcore1_reg_file = driver.addr_map.get_reg_file_by_address(0x0);
       xcore2_reg_file = driver.addr_map.get_reg_file_by_address(0x100);
       
       // Activate the first serial port, located at address 0x0.
       do xcore_xbus_write keeping {   
           .data == 0xaa;
           .static_item == xcore1_reg_file;
       }; 
       
       // Activate the second serial port, located at address 0x100.
       do xcore_xbus_write keeping {
           .data == 0xbb;
           .static_item == xcore2_reg_file;
       };
       wait [200];
       stop_run()
   };
};
'>
