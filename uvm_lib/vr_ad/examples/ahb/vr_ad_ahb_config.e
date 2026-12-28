~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ahb_config.e

Title       : Registers + AHB eVC, config file.

Description : 
   
   This file provides the basic connection between the register package 
   and the vr_ahb eVC. The code was taken from the template file 
   (vr_ad_ahb_template.e) with a few changes:
   o Registers and register files are created in a separate file 
     (vr_ad_ahb_regs.e)
   o SLAVE_DUT contains a local address map with 1400 bytes, ( this is 
     the SLAVE_DUT address space according to the ahb configuration ).
     The regsiter file is added into the local address map, and the local 
     address map is added to the global address map at offset 0.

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
// 1. Implementing vr_ad_execute_op() for the AHB eVC.
////////////////////////////////////////////////////////////
extend vr_ahb_master_seq_kind : [VR_AD_REG_SEQ];
extend vr_ahb_master_seq_driver {
   // A dedicated sequence for the register access, to be used in
   // the vr_ad_execute_op().
    reg_seq : VR_AD_REG_SEQ vr_ahb_master_seq;
    keep reg_seq.driver == me;
    randomized : bool;
    
    translate_op_2_ahb (op_item : vr_ad_operation) : 
                                  list of vr_ahb_burst_info is {
       var burst_info : vr_ahb_burst_info = new;
       burst_info.burst_faddr = op_item.address;
       if op_item.get_num_of_bytes() in [1,2,4] {
          burst_info.burst_size = 
          ilog2(op_item.get_num_of_bytes()).as_a(vr_ahb_transfer_size);
          burst_info.burst_kind = SINGLE;
       } else {
          burst_info.burst_size = BYTE;
          burst_info.burst_kind = INCR;
       };
       
       if op_item.direction == WRITE { 
          // Write a single register
          if op_item.get_num_of_bytes() in [1,2,4] {
             //                    burst_info.burst_data.add(reg_op.reg.read_reg_val().as_a(vr_ahb_data));
             burst_info.burst_data.add(op_item.get_data());
          } else {
             burst_info.burst_data.add(op_item.get_lob_data().as_a(list of vr_ahb_data));
          };
       };
       burst_info.burst_incr_size = 
         op_item.get_num_of_bytes()/ipow(2,burst_info.burst_size.as_a(int));
       result.add(burst_info);
    };
    
    vr_ad_execute_op(op_item: vr_ad_operation): list of byte @clock is { 
        var bursts_info_orig : list of vr_ahb_burst_info = 
          translate_op_2_ahb(op_item);
        var burst_info : list of vr_ahb_burst_info  ;
        if randomized {
            gen burst_info keeping {
                it.is_a_permutation(bursts_info_orig);
            };
        } else {
            burst_info = bursts_info_orig;
        };
        
        for each (b) in burst_info {
            if op_item.direction == WRITE { 
                if op_item.blocking_access {
                    reg_seq.write(op_item.address, b.burst_data, b.burst_kind, 
                                  b.burst_size);
                } else {
                    reg_seq.vr_ad_non_blocking_write(op_item.address, b.burst_data, 
                                                     b.burst_kind, b.burst_size);
                };
            } else { 
                // Read a single register
                if op_item.blocking_access {
                    result = pack(packing.low,reg_seq.read(op_item.address, 
                                                           b.burst_kind, b.burst_size));
                } else {
                    reg_seq.vr_ad_non_blocking_read(b);
                    start vr_ad_update_op(op_item, reg_seq.burst);
                };
            }; 
        };
    };
    
    vr_ad_update_op(op : vr_ad_operation, burst : vr_ahb_master_driven_burst) @clock is {
        sync true(burst.transaction_finished == TRUE); -- transaction ended
        var transaction_data: list of byte = 
          get_lob_from_data(burst.get_transaction_data(),burst.size);
        
        op.set_lob_data(pack(packing.low,transaction_data));
        emit op.ended; 
    };
    
    get_lob_from_data(data: list of vr_ahb_data, hsize: vr_ahb_transfer_size): list of byte is {
        var s : uint(bits:3) = hsize.as_a(uint(bits:3));
        for each in data {
            var bytes : list of byte = pack(packing.low,it);
            result.add(bytes[0 .. ((1<<s)-1)]);
        };
    };
};

//////////////////////////////////////////////////////////////////////
// 2. Adding the address map, register files, and the registers.
//////////////////////////////////////////////////////////////////////

// Instantiate the address map and the register sequence driver (RSD)
// Registers and register file are created in a separate file.
extend SLAVE_DUT vr_ahb_env {
    addr_map   : vr_ad_map;                          // Address map
    rsd : vr_ad_sequence_driver is instance;         // RSD
    keep rsd.addr_map == value(addr_map);
    keep rsd.default_bfm_sd == active_masters[1].driver;
    
    // add SLAVE_DUT map to global address map
    connect_pointers() is also {
        var dut_agent := passive_slaves[0].as_a(SLAVE_DUT vr_ahb_slave);
//          slaves[0].as_a(SLAVE_DUT vr_ahb_slave);
        addr_map.add_with_offset(0, dut_agent.lmap);
        dut_agent.lmap_base_addr = 0;
    };
};
// Add the slave local address space.
extend SLAVE_DUT vr_ahb_slave {
    lmap : vr_ad_map;                // Local address map
    keep soft lmap.size == 1400; 
    !lmap_base_addr : vr_ad_addr_t;  // Base address of the loacal map
};

//////////////////////////////////////////////////////////////////////
// 3. Extending the monitor to update the register model.
//////////////////////////////////////////////////////////////////////
extend SLAVE_DUT SLAVE vr_ahb_agent_monitor {
    
    !lmap : vr_ad_map;              // Reference to the agent's lmap
    !lmap_base_addr : vr_ad_addr_t; // Copy of the agent base address value
    
   on tr_ended {
      if((cur_transfer.kind in [NONSEQ,SEQ]) and 
       (cur_transfer.response == OKAY)) {
         var current_data : list of byte = 
         get_data_from_transfer(cur_transfer);
         var current_addr : vr_ahb_address = get_addr_from_transfer(cur_transfer);
         if (cur_transfer.direction == WRITE) {
            lmap.update(current_addr - lmap_base_addr,current_data,{});
         } else {
            compute lmap.compare_and_update(current_addr - 
             lmap_base_addr,current_data);
         }; 
      };
   };
   
   //--------------------------------------------------------------------------
   // AHB enhancments for getting current transfer data
    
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
        if config.endian in [BYTE_INVARIANT_BIG_ENDIAN,BIG] {
            if config.endian == BYTE_INVARIANT_BIG_ENDIAN and 
              data_width_in_bytes > 4 { // Swap words to make addresses sequential
                var num_of_words:= data_width_in_bytes / 4;
                
                for k from 0 to num_of_words-1 {
                    var j:= num_of_words - k;
                    result[32*j-1:32*(j-1)] = data[32*(k+1)-1:32*k];
                };
            };
            
            // Reverse bytes
            -- unpack(packing.low_big_endian, result, result);
            
        };
        
       // Now that we have reversed data (in result) the offset shifting is the
       // same for LITTLE and BIG endianess
       if t_bytes < data_width_in_bytes {
          if config.endian == LITTLE {
             result = result >> ((address % data_width_in_bytes)*8);
          } else {
             var addr_aligned : uint(bits:2) = ~(address % data_width_in_bytes);
             if size != BYTE {
                addr_aligned[size.as_a(uint)-1:0] = 0;
             };
             result = result >> (addr_aligned *8);
          };
       };
    };
   
   get_data_from_transfer(c_trans: vr_ahb_env_monitor_transfer) : 
     list of byte is {
      var data_as_full := align_data(c_trans.data,c_trans.size,c_trans.address);
      var num_of_bytes : uint = (1<<c_trans.size.as_a(uint));
      for i from 0 to (num_of_bytes - 1) {
         result.add(data_as_full[((i+1) * 8) -1:i*8].as_a(byte));
      };
   };
   
   get_addr_from_transfer(c_trans: vr_ahb_env_monitor_transfer) : 
     vr_ahb_address is {
      result = c_trans.address;
      if config.endian in [BYTE_INVARIANT_BIG_ENDIAN,BIG] {
         result[1:0] = ~(result[1:0]);
         if c_trans.size != BYTE {
             result[c_trans.size.as_a(uint)-1:0] = 0;
         };
      };
   }; 
   //--------------------------------------------------------------------------
   
};
// Update monitor references - lmap, lmap_base_addr
extend SLAVE_DUT vr_ahb_slave {
    run() is also {
        if monitor is a SLAVE_DUT SLAVE vr_ahb_agent_monitor (sm) {
            sm.lmap = lmap;
            sm.lmap_base_addr = lmap_base_addr;
        };
    };
};

----------------------------------------------------------------------
extend MAIN vr_ad_sequence {
    keep soft prevent_test_done;
};


// extend vr_ad_reg {
//     post_access(direction: vr_ad_rw_t) is only {
//         out ("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa");
//         messagef(NONE, "post_access %s", direction);
//         if (direction == READ) {
//             messagef(NONE, "read happened");
//         };
//     };
// };




'>
