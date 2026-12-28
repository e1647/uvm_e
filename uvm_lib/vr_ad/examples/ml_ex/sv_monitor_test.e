~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : sv_monitor_test.e

Title       : vr_ad test - vr_ad updated by sv monitor  

Created     : 2014

Description : In this test, the vr_ad shadow model is expected to be updated 
              by a monitor implemented in SV
        
              SV pushing data to vr_ad.             
            
Notes       :
//----------------------------------------------------------------------------
//----------------------------------------------------------------------------
//   Copyright 2013 Cadence Design Systems, Inc.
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
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

<'
import env;


extend vr_ad_tlm_if {
    connect_ports() is also {
        // open vr_ad to updates from sv
        do_bind(put_mem_data, external);
        do_bind(put_reg_value, external);
    };
};


// at end of test - check mem and registers were updated as expected
extend env {
    check() is also {
        var d1 := addr_map1.fetch(0, 4);
        check that d1[0] == 0x13; // got from SV
        check that d1[1] == 0xa;  // filled in run()
        check that d1[2] == 0xa;  // filled in run()

        // test scenario never touched this, expected to be 0
        var d2 := addr_map2.fetch(0, 4);
        for each in d2 {
            check that it == 0;
        };
       

        // this reg_2 updated by SV
        var d3 := reg_file2.regs_2[0].get_cur_value();
        check that d3 == 0xfe77bbaa;
        
        // this reg_2 was not updated by SV
        var d4 := reg_file1.regs_2[0].get_cur_value();
        check that d4 == 0x3456789a;
        
        
    };
};
'>