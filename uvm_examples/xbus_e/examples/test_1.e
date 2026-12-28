/*------------------------------------------------------------------------- 
File name   : test_1.e
Title       : XBus UVC demo - example testcase file
Project     : XBus UVC
Created     : 2008
Description : Example testcase file for demo purposes.
            : Master0 sends 10..12 transfers
            : Master1 sends 1..5 transfers
            : The slaves respond with error for every transfer longer than 4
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

// import the UVC configuration file (which in turn imports the XBus UVC)
import xbus_e/examples/xbus_config;


// Some to Slave 0, some - to Slave 1
extend MASTER_0 MAIN MAIN_TEST xbus_master_sequence {

    body() @driver.clock is only {
        
        var data : uint(bits:64);
        var i    : uint = 0;
        
        data = 0x1122334455667788;
        write(8, 0x1000 + i * 64, data);
        message(LOW, "WRITE DATA = ", data);
        data = read(8, 0x1000 + i * 64);
        message(LOW, "READ DATA = ", data);
        check that data == 0x1122334455667788;
        
        i = 1;
        data = 0xaabbccdd;
        write(4, 0x8000 + i * 64, data);
        message(LOW, "WRITE DATA = ", data);
        data = read(4, 0x8000 + i * 64);
        message(LOW, "READ DATA = ", data);
        check that data ==  0xaabbccdd; 
        
    };
};



'>

