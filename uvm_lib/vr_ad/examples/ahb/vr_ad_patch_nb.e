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
package vr_ad;
extend vr_ad_operation {
   blocking_access : bool;
   keep parent_sequence is a vr_ad_sequence => soft  
     blocking_access == parent_sequence.as_a(vr_ad_sequence).blocking_access;
   set_lob_data(rdata : list of byte) is empty;
   event ended;

   when MEM'op_mode vr_ad_operation {
       set_lob_data(rdata : list of byte) is {
          data = rdata.copy();
       };
      };
    when REG'op_mode vr_ad_operation {
       set_lob_data(rdata : list of byte) is {
          reg.update_body(0,rdata,{},{},FALSE,FALSE);
       };
    };
 };

extend vr_ad_sequence {
   blocking_access : bool;
   keep soft blocking_access == TRUE;
   keep parent_sequence is a vr_ad_sequence => soft  
     blocking_access == parent_sequence.as_a(vr_ad_sequence).blocking_access;
 };
'>
