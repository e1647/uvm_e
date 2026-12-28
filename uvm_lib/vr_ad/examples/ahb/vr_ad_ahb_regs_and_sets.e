~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_regs_and_sets.e

Title       : Registers + AHB eVC example.

Description : 
   This demo file is a merge between Registers sequence and Address 
   mapping sequence.
   It uses virtual sequences, and reuse the scenario of the 2 examples
   vr_ad_ahb_sets.e and vr_ad_ahb_regs_test.e, in sub sequences.

Developers  : Patrick Oury and 
              Olivier Schuler

Notes       : Modified by e1647: developer email addresses removed.
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2012 Cadence Design Systems, Inc.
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
import vr_ad_ahb_config; 
import vr_ad_ahb_regs;

-- 1 Define the virtual sequence
sequence vr_ad_reg_and_set_sequence using created_driver = reg_set_driver;

-- 2 Add the 2 drivers to the virtual driver
extend reg_set_driver {
	reg_driver : vr_ad_sequence_driver;
	M1_driver  : vr_ahb_master_seq_driver;
	
	get_sub_drivers() : list of any_sequence_driver is {
		return {reg_driver;M1_driver};
	};
	
	event clock is only @sys.any;
	
};

-- 3 Instantiate the virtual driver
extend SLAVE_DUT vr_ahb_env {   
   system_driver : reg_set_driver is instance;
       keep system_driver.reg_driver == rsd;
       keep system_driver.M1_driver == active_masters[1].driver;
   
};


-- 3 The Main sequence body is just initiating the address map,
-- and then send an init register sequence

extend MAIN vr_ad_reg_and_set_sequence {
	
	!reg_init_seq  : INIT vr_ad_sequence;
	!addr_map_seq  : CONCURRENT vr_ahb_master_seq;
	
	body() @driver.clock is only {
        driver.raise_objection(TEST_DONE);
		message(LOW, "Running virtual sequence");
           	do reg_init_seq keeping { .driver == driver.reg_driver; };
		do addr_map_seq keeping { .driver == driver.M1_driver; };
		driver.drop_objection(TEST_DONE);
	};	
};

// Adding slave 0 address space set to the address map.
extend vr_ad_map {
   s0_dut_set : vr_ad_set;
   connect_pointers() is also {
      // Slave 0 address space is:  0x0..0x1400.
      add_segment(s0_dut_set,0x0,0x1400);
   };
};


// Address Map sub sequence
extend vr_ahb_master_seq_kind : [CONCURRENT];
extend CONCURRENT M1 vr_ahb_master_seq {
   !wr_seq: WR vr_ahb_master_seq;
   ad_map : vr_ad_map;
       keep ad_map == driver.get_enclosing_unit(SLAVE_DUT vr_ahb_env).addr_map;
   body() @driver.clock is only {
      driver.raise_objection(TEST_DONE);
      all of {
         {
            // Allocate address space for the sequence
            var wr_area : vr_ad_set = 
            ad_map.alloc_from_set(ad_map.s0_dut_set,0x100,0x1000,16,16,16);
            do wr_seq keeping {
               .address == wr_area.get_address();
               .data.size() == 16;
            };
            // Deallocate the set to enable reuse of the address
            ad_map.dealloc_to_set(ad_map.s0_dut_set,wr_area);
         }; 
         {
            // Allocate address space for the sequence
            var wr_area : vr_ad_set = 
            ad_map.alloc_from_set(ad_map.s0_dut_set,0x100,0x1000,16,16,16);
            do wr_seq keeping {
               .address == wr_area.get_address();
               .data.size() == 16;
            };
            // Deallocate the set to enable reuse of the address
            ad_map.dealloc_to_set(ad_map.s0_dut_set,wr_area);
         }; 
      };
      driver.drop_objection(TEST_DONE);
   }; 
};


extend vr_ahb_master_seq_kind:[WR];
extend WR vr_ahb_master_seq {
   address: vr_ahb_address;
   data   : list of byte;
    body() @driver.clock is only {
       
       do burst keeping {
          .kind == INCR16;
          .first_address == address;
          .direction == WRITE;
          .size == BYTE;
          .data == data.as_a(list of vr_ahb_data);
       }; 
       
       do burst keeping {
          .kind == INCR16;
          .first_address == address;
          .direction == READ;
          .size == BYTE;
       };
       // Wait to the data
       sync true(burst.transaction_finished == TRUE);
       check that burst.data == data.as_a(list of vr_ahb_data)
         else dut_error("Read data - ",burst.data,
          " is different from the the written data - ",data);
    }; 
 }; 

// The INIT vr_ad_sequence
extend vr_ad_sequence_kind : [INIT];

extend INIT vr_ad_sequence { 
   !reg_config_A : EX_CFG_A vr_ad_reg; 
   !reg_config_B : EX_CFG_B vr_ad_reg; 
 
   body() @driver.clock is only { 
      
      //
      var regs : list of vr_ad_reg = 
        driver.addr_map.get_regs_by_kind(EX_CFG_B);
      
      write_reg reg_config_A;
      
      // Write to the first register instance in cfg1_regs list
      write_reg {.static_item == regs[0]} reg_config_B {
         .f3 == 0;.f4 == 0
      };
      
      // Write to the second register instance in cfg1_regs list
      write_reg {.static_item == regs[1]} reg_config_B {
         .f3 == 0;.f4 == 1
      };
    
      // Read from the first register instance in cfg1_regs list
      read_reg {.static_item == regs[0]} reg_config_B; 
      // Check the value
      check that reg_config_B.f4 == 0;
      
      // Read from the second register instance in cfg1_regs list
      read_reg {.static_item == regs[1]} reg_config_B; 
      // Check the value
      check that reg_config_B.f4 == 1;
   }; 
};


// Disable MAIN sequences of both AHB and AD
extend MAIN vr_ahb_master_seq {
    body() @driver.clock is only {
	
	};
};

extend MAIN vr_ad_sequence { 
    body() @driver.clock is only {
	};
};

// For simplicity, make response ONLY_OKAY
extend vr_ahb_slave_driven_burst_response {
   keep kind == ONLY_OKAY;
};


// Response should be OKAY, to make the example simple
extend MAIN vr_ahb_slave_seq {
   body() @driver.clock is only {
      do response keeping {
         .kind == ONLY_OKAY;
      }; 
   }; 
}; 

// MAIN sequence will handle stop condition, don't use any other mechanism
extend SLAVE_DUT vr_ahb_env {
   keep stop_condition == NONE;
};

// MAIN register sequence will handle stop condition, 
extend SLAVE_DUT vr_ahb_env {
   keep stop_condition == NONE;
};

extend sys {
   setup() is also {
      // make these checks warnings:
      set_check("/un-mapped address/",WARNING);
      specman("trace seq log");      
   };
};

'>


