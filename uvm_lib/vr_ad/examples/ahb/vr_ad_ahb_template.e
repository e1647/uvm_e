~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_template.e

Title       : Configuration template for AHB eVC

Created     : 2003

Description : 
   
   This file is a template for connecting the vr_ad package with
   the AHB eVC, the main steps are:
   1. Implementing vr_ad_execute_op() for the AHB eVC.
   2. Adding the address map, register files, and the registers.
   3. Extending the monitor to update the register model.
   4. Write a register sequence

Notes       :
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
import vr_ad/e/vr_ad_top; 
import vr_ahb/examples/slave_dut/vr_ahb_slave_dut_config;
import vr_ad_ahb_nb_seq;

////////////////////////////////////////////////////////////
// 1. Implementing vr_ad_execute_op() for the specific eVC.
////////////////////////////////////////////////////////////
extend vr_ahb_master_seq_kind : [VR_AD_REG_SEQ];
extend vr_ahb_master_seq_driver {
   
   // A dedicated sequence for the register access, to be used in
   // the vr_ad_execute_op().
   reg_seq : VR_AD_REG_SEQ vr_ahb_master_seq;
       keep reg_seq.driver == me;
   
  
   // vr_ad_execute_op() translates a vr_ad operation into an AHB burst.
   // The translation is done according to the following list:
   // 1 byte  size registers => SINGLE BYTE      ahb burst
   // 2 bytes size registers => SINGLE HALF_WORD ahb burst
   // 4 bytes size registers => SINGLE WORD      ahb burst
   //   Other register sizes => INCR BYTE        ahb burst
   //
   // This method supports blocking access and non-blocking access:
   // For non blocking access it does not wait for the burst to end
   // and allows back-to-back transactions.

   vr_ad_execute_op(op_item: vr_ad_operation): list of byte @clock is 
   { 
      if op_item is a REG vr_ad_operation (reg_op) { 
         var burst_info : vr_ahb_burst_info = new;
         burst_info.burst_faddr = op_item.address;
         if reg_op.reg.get_size() in [1,2,4] {
            burst_info.burst_size = 
            ilog2(reg_op.reg.get_size()).as_a(vr_ahb_transfer_size);
            burst_info.burst_kind = SINGLE;
         } else {
            burst_info.burst_size = BYTE;
            burst_info.burst_kind = INCR;
         };
           
         if op_item.direction == WRITE { 
            // Write a single register
            if reg_op.reg.get_size() in [1,2,4] {
               burst_info.burst_data.add(reg_op.reg.read_reg_val().as_a(vr_ahb_data));
            } else {
               burst_info.burst_data.add(reg_op.reg.fetch(0,reg_op.reg.get_size()).as_a(list of vr_ahb_data));
            };
            if reg_op.blocking_access {
               reg_seq.write(burst_info.burst_faddr, burst_info.burst_data, 
                burst_info.burst_kind, burst_info.burst_size);
            } else {
               reg_seq.vr_ad_non_blocking_write(burst_info.burst_faddr , 
                burst_info.burst_data, burst_info.burst_kind, 
                burst_info.burst_size);
            };
         } else { 
            // Read a single register
            if reg_op.blocking_access {
               result = pack(packing.low,reg_seq.read(burst_info.burst_faddr, 
                burst_info.burst_kind, burst_info.burst_size));
            } else {
               reg_seq.vr_ad_non_blocking_read(burst_info);
               start vr_ad_update_op(op_item, reg_seq.burst);
            };
         }; 
      }; 
   };
   
   vr_ad_update_op(op : vr_ad_operation, burst : vr_ahb_master_driven_burst) @clock is {
      sync true(burst.transaction_finished == TRUE); -- transaction ended 
      op.set_lob_data(pack(packing.low,burst.get_transaction_data()));
      emit op.ended; 
   };
};

//////////////////////////////////////////////////////////////////////
// 2. Adding the address map, register files, and the registers.
//////////////////////////////////////////////////////////////////////

// Declare EX_REG_FILE
extend vr_ad_reg_file_kind : [EX_REG_FILE];
extend EX_REG_FILE vr_ad_reg_file {
   // Register file occupies 256 addresses
   keep size == 256;
};

// Declare EX_CFG_A register and add it to the EX_REG_FILE register file.
reg_def EX_CFG_A EX_REG_FILE 0x0 {
   reg_fld f1 : uint(bits:1)  : RW : 0 : cov;
   reg_fld f2 : uint(bits:31) : RW : 0;
};

// Declare EX_CFG_B register and add it to the EX_REG_FILE register file. 
reg_def EX_CFG_B EX_REG_FILE 0x4 {
   reg_fld f3 : uint(bits:2)  : RW : 0 : cov;
   reg_fld f4 : uint(bits:30) : RW : 0;
};


// Add the address map and the register sd (RSD) to the AHB env.
// Instantiate the register_file (not necessarily in the ahb env),
// and allocate its address space from the address map.
extend SLAVE_DUT vr_ahb_env {
   addr_map   : vr_ad_map;
   rsd        : vr_ad_sequence_driver is instance;
       keep rsd.addr_map == value(addr_map);
       keep rsd.default_bfm_sd == active_masters[1].driver;
   
   reg_file   : EX_REG_FILE vr_ad_reg_file;
   
   // Add the register file to global address map
   connect_pointers() is also {
      addr_map.add_with_offset(0, reg_file);
   };
};


//////////////////////////////////////////////////////////////////////
// 3. Extending the monitor to update the register model.
//////////////////////////////////////////////////////////////////////
extend SLAVE_DUT SLAVE vr_ahb_agent_monitor {
   
   !p_addr_map : vr_ad_map;
   
   connect_pointers() is also {
      p_addr_map = get_enclosing_unit(SLAVE_DUT vr_ahb_env).addr_map;
   };
  
   on tr_ended {
      if((cur_transfer.kind in [NONSEQ,SEQ]) and (cur_transfer.response == OKAY)) {
         var current_data : list of byte = get_data_from_transfer(cur_transfer);
         
         if (cur_transfer.direction == WRITE) {
            // On WRITE - update the e register model
            p_addr_map.update(cur_transfer.address,current_data,{});
         } else {
            // On READ - compare the data read on the bus with the e register model
            compute p_addr_map.compare_and_update(cur_transfer.address,current_data);
         }; 
      };
   };
};

//////////////////////////////////////////////////////////////////////
// 4. Write a register sequence.
//////////////////////////////////////////////////////////////////////
extend vr_ad_sequence_kind : [EX_MY_FIRST_REG_SEQ];
extend EX_MY_FIRST_REG_SEQ vr_ad_sequence { 
   !ex_cfg_A : EX_CFG_A vr_ad_reg; 
   !ex_cfg_B : EX_CFG_B vr_ad_reg; 
   body() @driver.clock is only { 
      
      // Write a random value
      write_reg ex_cfg_A;
      // Write a specific field values
      write_reg ex_cfg_B {.f3 == 0;.f4 == 1};
      // Write a value to the entire register
      write_reg ex_cfg_A val 0xaaaaaaaa;
      // Read the register
      read_reg ex_cfg_B;
      
      if not blocking_access {
         // Wait for the read access to end
         wait @op.ended;  
      };
      
      // Check the register value
      check that ex_cfg_B.f4 == 1; 
   };
};

extend MAIN vr_ad_sequence {
   keep soft prevent_test_done;
   !seq : EX_MY_FIRST_REG_SEQ vr_ad_sequence;
   body() @driver.clock is only {
      do seq keeping {
         .blocking_access == FALSE;
      };
      do seq keeping {
         .blocking_access == TRUE;  // Also the default;
      };
   };
};

// Don't generate ahb sequences
extend MAIN vr_ahb_master_seq {
   keep count == 0;
};


////////////////////////////////////////////////////////////////////////////
// AHB enhancements for getting current transfer data (in a list of byte).
// We define the method: get_data_from_transfer(vr_ahb_env_monitor_transfer)
////////////////////////////////////////////////////////////////////////////
extend SLAVE_DUT SLAVE vr_ahb_agent_monitor {
   
   !config : vr_ahb_slave_config;
   !data_width_in_bytes : uint;
   
   run() is also {
      config =  get_enclosing_unit(vr_ahb_slave).config;
      data_width_in_bytes = config.data_width / 8;
   }; 
   
   align_data(data: vr_ahb_data,
              size: vr_ahb_transfer_size,
              address: vr_ahb_address): vr_ahb_data is {

      var t_bytes:= 1 << size.as_a(uint); // Number of bytes in the transfer
      result = data;
      
      // If endianess is BIG reverse the bytes of the data
      if config.endian == BIG {
         if data_width_in_bytes > 4 { // Swap words to make addresses sequential
            var num_of_words:= data_width_in_bytes / 4;

            for k from 0 to num_of_words-1 {
               var j:= num_of_words - k;
               result[32*j-1:32*(j-1)] = data[32*(k+1)-1:32*k];
            };
         }; // if data_width_in_bytes > 4 

         // Reverse bytes
         unpack(packing.low_big_endian, result, result);
         
      }; // if config.endian == BIG
      
      // Now that we have reversed data (in result) the offset shifting is the
      // same for LITTLE and BIG endianess
      if t_bytes < data_width_in_bytes {
         result = result >> ((address % data_width_in_bytes)*8);
      };
   }; 
   
   get_data_from_transfer(c_trans: vr_ahb_env_monitor_transfer) : list of byte is {
      var data_as_full := align_data(c_trans.data,c_trans.size,c_trans.address);
      var num_of_bytes : uint = (1<<c_trans.size.as_a(uint));
      for i from 0 to (num_of_bytes - 1) {
         result.add(data_as_full[((i+1) * 8) -1:i*8].as_a(byte));
      };
   };
};

// Must add this constraint in order to generate bursts correctly
// (inside the sequence.write() method).
extend WRITE vr_ahb_master_driven_burst {
    keep kind == INCR => data.size() == incr_size;
};

// For simplicity, make response ONLY_OKAY
extend vr_ahb_slave_driven_burst_response {
   keep kind == ONLY_OKAY;
};

// MAIN register sequence will handle stop condition, 
extend SLAVE_DUT vr_ahb_env {
   keep stop_condition == NONE;
};           


'>
