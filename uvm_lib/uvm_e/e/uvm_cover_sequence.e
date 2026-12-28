## UVC MSI mode checksum: 1223340066
/*------------------------------------------------------------------------- 
File name   : uvm_util_cover_sequence.e
Title       : Collect coverage of sequences
Project     : UVM
Created     : March 2004
Description : Collect sequence coverage macro:
            :    collect coverage of the requested sequence
            :    cover group  : cover_sequence
            :    sample event : ended
            :    cover item   : kind
            : options: sample on another (already existing) event.
            :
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
define <uvm_cover_seq'statement> 
"cover_sequence <seq_name'name>[ using <sample_event'name>]" as {
    extend  <seq_name'name> {
        -- By default, cover the sequence after it ended
        event cover_seq is cycle @<sample_event'name|ended>;

        cover cover_seq is {
            item kind ;
        }; 
    }; 
}; -- define <uvm_util_cover_seq'statement> 
'>

Usage example:

Assuming a sequence is defined as:

 sequence xbus_master_sequence using 
        testflow = TRUE, 
        item = MASTER xbus_trans_s,
        created_driver = xbus_master_driver_u;



Covering it can be done using:

  cover_sequence xbus_master_sequence;

