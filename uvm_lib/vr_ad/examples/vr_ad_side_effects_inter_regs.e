~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_side_effects_inter_regs.e

Title       : Side effects between registers

Description : Modeling side effects between registers
   In this example, writing '1' to the EX_REG_EN register "locks" the 
   EX_REG_CTL register list, making it read-only. When EX_REG_EN clears, 
   EX_REG_CTL changes back to read-write.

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
import vr_ad/e/vr_ad_top;

reg_def EX_REG_EN {
   reg_fld enable     : uint;
   
   event reg_changed;
   
   // Update the register content on any HDL change.
   on reg_changed {
      update(0,pack(packing.low,read_reg_val_backdoor()),{});
   };
   
   set_static_info() is also {
      set_backdoor_path("~/top/r0");
   };
};

reg_def EX_REG_CTL { 
   reg_fld enable     : bool;
   reg_fld cmd        : uint(bits:31);
   
   indirect_access(direction : vr_ad_rw_t, ad_item : vr_ad_base) is {
      if direction == WRITE and ad_item is a EX_REG_EN vr_ad_reg (en_reg) {
         if en_reg.read_reg_val() == 1 {
            static_info.wmask = 0;
         } else {
            static_info.wmask = 0xffffffff;
         };
         message(LOW,"Change compare_mask of: ",me," to: ",static_info.wmask);
      };
   };
};

extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   %en_reg    : EX_REG_EN  vr_ad_reg;
   %ctrl_regs[4] : list of EX_REG_CTL vr_ad_reg;
   
   keep size == 16;
   keep addressing_width_in_bytes == 4;
   
   post_generate() is also {
      add_with_offset(0, en_reg);
      for each (p) in ctrl_regs {
         add_with_offset(index+1, p);
         
         // "Connect" the two registers.
         // reg_en will inform the control registers of any change
         // in its content (by calling their indirect_access() method)
         en_reg.attach(p);
      }; 
      
      // Set the backdoor path
      ctrl_regs[0].set_backdoor_path("~/top/r1");
      ctrl_regs[1].set_backdoor_path("~/top/r2");
      ctrl_regs[2].set_backdoor_path("~/top/r3");  
      ctrl_regs[3].set_backdoor_path("~/top/r4");  
   };
};

extend sys {
   u : ex_c_bus_env is instance;
};

unit ex_c_bus_env {
   reg_file : EX_FILE vr_ad_reg_file;
   addr_map : vr_ad_map;
   dummy_driver : dummy_driver is instance;;
   rsd      : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
       keep soft rsd.default_bfm_sd == dummy_driver;

   clock : in event_port is instance;
   keep bind(clock, external);
   keep clock.hdl_path() == "~/top/clk";
   keep clock.edge() == rise;
   
   // This event is currently implemented without ports
   event ex_reg_en_change is change('~/top/r1') @sim;
   on ex_reg_en_change {
      emit reg_file.en_reg.reg_changed;
   };
   
   connect_pointers() is also {
      addr_map.add_with_offset(0,reg_file);
   };
};

extend vr_ad_sequence_kind : [TEST1];
extend TEST1 vr_ad_sequence {
   !preg : EX_REG_CTL vr_ad_reg;
   !ereg : EX_REG_EN  vr_ad_reg;
   body() @driver.clock is only {      
      // Clear EX_REG_EN
      write_reg ereg {.enable == 0};
      // Verify that EX_REG_CTL is write enabled
      message(LOW, "Writing to EX_REG_CTL");
      write_reg {.address == 1} preg {.enable == TRUE};
      write_reg {.address == 4} preg {.enable == TRUE};
      
      // Check the registers
      read_reg {.address == 1} preg;
      check that preg.enable == TRUE;
      read_reg {.address == 4} preg;
      check that preg.enable == TRUE;
      
      // Simulate a DUT internal register change
      '~/top/r0' = 1;
      wait cycle;
      
      // Verify that EX_REG_CTL is read-only 
      message(LOW, "Writing to EX_REG_CTL");
      write_reg {.address == 1} preg {.enable == FALSE};
      write_reg {.address == 4} preg {.enable == FALSE};

      // Check the registers
      read_reg {.address == 1} preg;
      check that preg.enable == TRUE;
      read_reg {.address == 4} preg;
      check that preg.enable == TRUE;
   }; 
};

extend MAIN vr_ad_sequence {
   !test1_seq : TEST1 vr_ad_sequence;
   keep prevent_test_done;
   body() @driver.clock is only {
      do test1_seq;
   };
};


//----------------------------------------------------------------------
// This example uses a dummy sequence driver
struct dummy_item like any_sequence_item {};

sequence dummy_sequence using 
    item = dummy_item,
    created_driver = dummy_driver;

extend dummy_driver {
   event clock is only cycle @ sys.any;
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is only {
      if op_item.direction == WRITE {
         sys.u.addr_map.update(op_item.address,op_item.get_lob_data(),{});
         sys.u.addr_map.get_reg_by_address(op_item.address).write_reg_val_backdoor(op_item.get_data())
      } else {
         result.add(sys.u.addr_map.fetch(op_item.address,op_item.get_num_of_bytes()));
      };
   };
};

'>
