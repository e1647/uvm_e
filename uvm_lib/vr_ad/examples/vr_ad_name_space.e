/*-------------------------------------------------------------------------  
File name   : mod_1_vr_ad_extensions.e 
Title       : UVC Extending vr_ad types
Project     : vr_ad examples
Created     : 2011
Description : 
            : Demonstrating how a module UVC can extend the vr_ad types, 
            : without affecting other vr_ad users in the environment.
            :
            :  1) Extend the vr_ad type, add control field. It is
            :     to have similar field with similar name in all
            :     vr_ad base types (driver, sequence, reg_file...)
            : 
            :     in this example - fields are named env_1 and env_2
            :
            :  2) The control field default value should be FALSE,
            :     set to TRUE under specific container (e.g. - env unit)
            :  
            :  3) All other additions to the vr_ad type should be added
            :     under the new sub-type
            : 
Notes       : 
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2011 Cadence Design Systems, Inc.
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
import uvm_e/e/uvm_e_top;
import vr_ad/e/vr_ad_top;
'>


  Env #1 contains:

    Address map,
    Register driver
  
    For simplification - no BFM defined. Just vr_ad related constructs.

    Extending vr_ad_sequence_driver under env_1 sub-type.
  
<'

unit env_1 like uvm_env {
    addr_map       : vr_ad_map;  
    reg_driver     : vr_ad_sequence_driver is instance;
    
    keep reg_driver.env_1 == TRUE;
};


// o Define new sub type, and add extensions under it

extend vr_ad_sequence_driver {
    env_1 : bool;
      keep soft env_1 == FALSE;
      keep sequence.env_1 == env_1;
    
    when env_1 vr_ad_sequence_driver {
        // Overide default definition of driver clock
        event clock is only {[10] } @sys.any;
    };
};

extend vr_ad_sequence {
    env_1 : bool;
    keep soft env_1 == FALSE;
};

extend MAIN env_1 vr_ad_sequence {
    body() @driver.clock is only {
        driver.raise_objection(TEST_DONE);
        message(LOW, " I am env_1 sequence ");
        wait [10] * cycle;
        driver.drop_objection(TEST_DONE);
  };
};
'>


  Env #2 contains:

    Address map,
    Register driver
  
    For simplification - no BFM defined. Just vr_ad related constructs.

    Adding members to the vr_ad_sequence_driver, under env_2 sub-type.
  
<'

unit env_2 like uvm_env {
    addr_map       : vr_ad_map;  
    reg_driver     : vr_ad_sequence_driver is instance;
    
    keep reg_driver.env_2 == TRUE;
};


// o Define new sub type, and add extensions under it

extend vr_ad_sequence_driver {
    env_2 : bool;
      keep soft env_2 == FALSE;
      keep sequence.env_2 == env_2;
    
    when env_2 vr_ad_sequence_driver {
        post_access_checks() is {
            message(LOW, "Doing checks ...");
            // Do some checks ...
        };
    };
};

extend vr_ad_sequence {
    env_2 : bool;
    keep soft env_2 == FALSE;
};

extend MAIN env_2 vr_ad_sequence {
    body() @driver.clock is only {
        driver.raise_objection(TEST_DONE);
        message(LOW, " I am env_2 sequence ");
        // Assume I am doing some read & write accesses ...
        wait [100] * cycle;
        driver.as_a(env_2 vr_ad_sequence_driver).post_access_checks();
        driver.drop_objection(TEST_DONE);
    };
};
'>



<'
extend sys {
    env_1 : env_1 is instance;
    env_2 : env_2 is instance;
};
'>
