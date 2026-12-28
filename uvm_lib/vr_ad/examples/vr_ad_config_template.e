~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_config_template.e

Title       : Register definitions and configuration template

Created     : 2003

Description : This file is a template for connecting the vr_ad package. 
   The main steps are:
   1. Implementing vr_ad_execute_op() for the specific eVC.
   2. Adding the address map, register files, and the registers.
   3. Extending the monitor to update the register model.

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
// Define address and data width (needed only for address or data above 32 bit)
// define      VR_AD_ADDRESS_WIDTH       64;
// define      VR_AD_DATA_WIDTH          64;

// Previous dependencies
import vr_ad/e/vr_ad_top;
import xcore/main_sve/main_sve_config;

////////////////////////////////////////////////////////////
// 1. Implementing vr_ad_execute_op() for the specific eVC.
////////////////////////////////////////////////////////////
extend xbus_master_sequence_kind : [REG_SEQ];
extend xbus_master_driver_u {
   reg_seq : REG_SEQ xbus_master_sequence;
   keep reg_seq.driver == me;
   vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is only {
      // Data size in bytes
      var data_size_in_byte : uint = op_item.get_lob_data().size();
      if op_item.direction == WRITE {
         reg_seq.write(data_size_in_byte, op_item.address, op_item.get_data())
      } else {
         result = pack(packing.low,
          reg_seq.read(data_size_in_byte, op_item.address));
      };
   };
};

//////////////////////////////////////////////////////////////////////
// 2. Adding the address map, register files, and the registers.
//////////////////////////////////////////////////////////////////////

// No need to extend the register file kind and add XCORE (already done in the
// xcore package)
extend XCORE vr_ad_reg_file {
   // Set the register file size
    keep soft size == 256;
};

// DUT Shadow Register definitions
//
//       NAME          REGFILE ADDR      
//       ----          ------- ---- 
reg_def  VR_AD_TX_DATA  XCORE  8'h00 { 
   // Custom Fields
   reg_fld data       : uint(bits:8) : RW : 0;
 
   // Register static info
   set_static_info() is {
      set_backdoor_path("tx_data");
      // Disable the automatic compare between data captured from the bus 
      // (by READ transactions) and the data stored in the model
      set_compare_mask(0);
   };
};

reg_def  VR_AD_TX_MODE  XCORE  8'h01 { 
   // Custom Fields
   reg_fld dest       : uint(bits:2)               : RW : 0 : cov;
   reg_fld frame_kind : [DATA,MESSAGE,A,B](bits:2) : RW : A : cov;
   reg_fld !resv      : uint(bits:4)               : R  : 0 : cov;
  
   // Register static info
   set_static_info() is {
      set_backdoor_path("tx_mode");
      set_compare_mask(0);
   };
};

extend VR_AD_TX_MODE vr_ad_reg {
   // Additional coverage definitions
   cover reg_access(kind == VR_AD_TX_MODE) is also {
      cross vr_ad_tx_mode_dest, vr_ad_tx_mode_frame_kind;
   };
   // Post access hook.
   // Check that frame_kind != B
   post_access(direction : vr_ad_rw_t) is {
      if direction == WRITE {
         check that frame_kind != B
         else dut_error("B is illegal value in ", me);
      };
   };
};

reg_def  VR_AD_RX_DATA  XCORE  8'h02 { 
   // Custom Fields
   reg_fld data        : uint(bits:8) : RW : 0;
   // Register hdl path
   set_static_info() is {
      set_backdoor_path("rx_data");
   };
};

reg_def  VR_AD_RX_MODE  XCORE  8'h03 { 
   // Custom Fields
   reg_fld dest       : uint(bits:2) : RW : 0 : cov;
   reg_fld frame_kind : uint(bits:2) : RW : 0 : cov;
   reg_fld par_err    : uint(bits:1) : RW : 0 : cov;
   reg_fld valid_frame: uint(bits:1) : RW : 0 : cov;
   reg_fld !resv      : uint(bits:2) : R  : 0 ;
   // Register hdl path
   set_static_info() is {
      set_backdoor_path("rx_mode");
   };
};
   
// Instantiate the register file.
// The most appropriate location is inside a module eVC that serves as a 
// reference model. You can also instantiate it in the appropriate agent
// in the interface eVC as demonstrated here.
extend XCORE_XBUS_AGENT xbus_agent_u {
   reg_file : XCORE vr_ad_reg_file;
};

// - Instantiate the address map and the RSD in xbus_env_u.
extend xbus_env_u {
   addr_map : vr_ad_map;
   reg_driver: vr_ad_sequence_driver is instance;
       keep reg_driver.addr_map == value(addr_map);
       keep reg_driver.default_bfm_sd == active_masters[0].driver;
   
   // Allocate addresses for the XCORE register file
   connect_pointers() is also {
      var reg_file : vr_ad_reg_file = 
        passive_slaves[0].as_a(XCORE_XBUS_AGENT xbus_agent_u).reg_file;
      addr_map.add_with_offset(0,reg_file);
   };
};
'>

