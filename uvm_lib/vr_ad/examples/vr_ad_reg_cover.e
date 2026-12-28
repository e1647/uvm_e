~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_cover

Title       : example of extending the register coverage model

Created     : 2003

Description : Extend the register coverage model:
              1. Ignore irrelevant register coverage
              2. Ignore READ direction of a specific register
              3. Add ranges to an exisiting definition
              4. Add cross cover of 2 registers
              5. Add cross cover of a register with an agent attribute
              6. Coverage of multiple registers of the same kind
              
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
import vr_ad/examples/vr_ad_cbus_config;
type vr_ad_cbus_agent_config_kind : [CNF_A, CNF_B];
reg_def VR_AD_STATUS {
   reg_fld fld_a : bool         : R  : FALSE : cov;
   reg_fld fld_b : uint(bits:7) : RW : 0;
};

extend XCORE vr_ad_reg_file {
   status_regs[4] : list of VR_AD_STATUS vr_ad_reg;
   post_generate() is also {
      for each (r) in status_regs {
         add_with_offset(5+index,r);
      };
   };
};

extend ex_c_bus_env {
   agent : vr_cbus_agent is instance;
   
   post_generate() is also {   
      // Add a reg-file to the address map
      addr_map.add_with_offset(0x100,agent.xcore);
   };
};

// 1. Ignore irrelevant register coverage
extend vr_ad_reg {
   cover reg_access is also {
      // 'prev' is a keyword that stands for "previous ignore definitions"
      // We use it here to implement "ignore is also", omitting 'prev' will
      // mean "ignore is only"
      item kind using also ignore = (prev or
      kind in [VR_AD_XBUS_ADDR,VR_AD_XBUS_DATA]);
   };
};

// 2. Ignore the READ direction in VR_AD_TX_DATA.
// Note that the item extention of "direction" must be under the base type,
// since the direction item is defined under the base type. So, you must
// use "extend vr_ad_reg" and not "extend VR_AD_TX_DATA vr_ad_reg":
extend vr_ad_reg {
   cover reg_access(kind == VR_AD_TX_DATA) is also {
      item direction using also ignore = direction == READ;
   };
};

// 3. Add ranges to an exisiting definition
// Note that the name of the cover item is a concatenation of the register name
// (in lower case) and the field name.
extend VR_AD_TX_DATA vr_ad_reg {
   cover reg_access(kind == VR_AD_TX_DATA) is also {
      item vr_ad_tx_data_data using also ranges = {
         range([0], "0");
         range([1..254],"1..254");
         range([255],"255");
      };
   };
};

unit vr_cbus_agent {
   xcore : XCORE vr_ad_reg_file; 
   // agent_config is an agent attribute that must be cross covered with 
   // some register attributes. 
   agent_config : vr_ad_cbus_agent_config_kind;
   
   // regs_accessing is an event that occurs whenever tx_mode or rx_mode regsisters
   // are accessed. 
   event regs_accessing is @xcore.vr_ad_rx_mode.reg_access or 
     @xcore.vr_ad_tx_mode.reg_access;
   
   cover regs_accessing is {
      item agent_config;
      item tx_mode_frame_kind : vr_ad_tx_mode_frame_kind = xcore.vr_ad_tx_mode.frame_kind;
      item rx_mode_frame_kind : uint(bits:2) = xcore.vr_ad_rx_mode.frame_kind;
      // 4. Add cross cover of 2 registers
      cross tx_mode_frame_kind, rx_mode_frame_kind;
      // 5. Add cross cover of a register with an agent attribute
      cross agent_config, rx_mode_frame_kind;
   };
};

// 6. Coverage of multiple registers of the same kind.
// By default all registers of the same kind are sampled together.
// If you want to cover each instance separately you must add a unique id 
// for each one of them and then use a cross coverage.

// The unique id is added in the static_info struct
extend vr_ad_reg_static_info {
   !reg_id : uint;
};

// Set a unique id for each register instance
extend XCORE vr_ad_reg_file {
   post_generate() is also {
      for each (r) in status_regs {
         r.static_info.reg_id = index;
      };
   }; 
};

extend VR_AD_STATUS vr_ad_reg {
   cover reg_access(kind == VR_AD_STATUS) is also {
      item reg_id : uint[0..3] = static_info.reg_id;
      cross reg_id,vr_ad_status_fld_a;
   };
};

extend MAIN vr_ad_sequence {
   keep count == 10;
};
'>
