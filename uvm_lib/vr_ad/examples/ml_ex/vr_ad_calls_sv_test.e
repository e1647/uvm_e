~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_calls_sv_test.e

Title       : vr_ad test - vr_ad seq-er using SV seq-er  

Created     : 2014

Description : This test configures the vr_ad to use an external seq-er
              as a default driver.
  
              and connect to the seq-er implemented in sv_seq_driver.sv
                                                     
            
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
    keep send_to_external.external_uvm_path() == "~/test.bus_sequencer.get_vr_ad_req";    
    connect_ports() is also {
        // connect to the SV seq-er 
        do_bind(send_to_external, external);
    };
};


extend vr_ad_sequence_driver {
    keep default_bfm_sd == sys.vr_ad_tlm_if.proxy_driver;
};

extend MAIN vr_ad_sequence {
    !reg_0 : REG_0 vr_ad_reg;
    !reg_1 : REG_1 vr_ad_reg;
    
    body() @driver.clock is only {
        driver.raise_objection(TEST_DONE);
        gen reg_0;
        write_reg  {.static_item == sys.env.reg_file1} reg_0 keeping {.data == 0x45};
        read_reg  {.static_item == sys.env.reg_file1}  reg_0;
        
        write_reg  {.static_item == sys.env.reg_file1} reg_1 val 0x0001020304050607;
        read_reg  {.static_item == sys.env.reg_file1 } reg_1;
        
        write_mem 0x100 0x3333;
        wait [100] * cycle;

        var d : list of byte;
        read_mem 0x100 d 2;
        wait [100] * cycle;
        driver.drop_objection(TEST_DONE);
    };
};


extend sys {
    post_generate() is also {
        specman ("set message sys MEDIUM");
    };
};

extend vr_ad_proxy_driver {
    vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is also {
        out("Test checking the data. ", op.direction);
        
        
        case op.address {
            0x400 : {
                // reg_0
                check that result[0] == 0x45;
            };
            0x408 : {
                // reg_1
                for each in result {print it; print index;check that it == index;};
                check that result.size() == 8;
            };
            0x100 : {
                // mem  
                for each in result {check that it == 0x33;};
                check that result.size() == 2;                
            };
        };
    };
};

///@@ read/write also from TCM


'>



;