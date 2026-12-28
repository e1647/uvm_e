// ----------------------------------------------------------------------------
// File name   :  error_test.e
// 
// Title       :  error_test.e
// 
// Project     :  uvm scbd
// 
// Developers  :  Yoav Lurie
// 
// Created     :  APR-2009
// 
// Description :  examples for scbd errors - scbd configuration file
// 
// Notes       :
// ----------------------------------------------------------------------------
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
<'
import uvm_scbd/e/uvm_scbd_top.e;
import error_scbd.e;
import error_env.e;

extend env_a_u {
    keep err_sb.global_ooo_depth == 1;// for ooo scenario in this test
};

'>


