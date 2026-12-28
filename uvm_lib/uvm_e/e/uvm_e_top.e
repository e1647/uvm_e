## UVC MSI mode checksum: 1606452193
/*-------------------------------------------------------------------------  
File name   : uvm_e_top.e
Title       : e utilities top
Project     : UVM
Created     : 2008
Description : 
Notes       : 
--------------------------------------------------------------------------- 
//----------------------------------------------------------------------
//   Copyright 2008-2009 Cadence Design Systems, Inc.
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
define UVM_E_VERSION_1_0;

import uvm_e/e/uvm_base_class.e;
import uvm_e/e/tf_util_top.e;
import uvm_e/e/uvm_cover_sequence.e;
import uvm_e/e/uvm_config.e;
import uvm_e/e/uvm_seq_utils.e;

#ifdef  SPECMAN_VERSION_12_20_OR_LATER {
    import uvm_e_uvm_e_api;
};



// Do not import by default. Scoreboard users should import this file
// import uvm_scbd/e/uvm_scbd_top.e;
'>

