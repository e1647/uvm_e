## UVC MSI mode checksum: 1005961945
// ----------------------------------------------------------------------------
// File name   :  uvm_scbd_top.e
// 
// Title       :  Macros used by the uvm_scoreboard
// 
// Project     :  uvm scbd
// 
// Description :  
// 
// Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2008-2012 Cadence Design Systems, Inc.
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
// ----------------------------------------------------------------------------

<'

#ifdef SPECMAN_VERSION_10_20_OR_LATER {
   define <scbd_old_msg'action> "scbd_msg[ ]\(<any>\)" as {
    // Specman or higher - ignore these messages. Replaced with msg
   };
};
#ifndef SPECMAN_VERSION_10_20_OR_LATER {
     define <scbd_old_msg'action> "scbd_msg[ ]\(<any>\)" as {
         // Old specman - use message()
         message(<any>);   
    };

    // Specman versions older than 10.2 - no SDM. Ignore msg_*
    define <msg_patch'action> "msg_<msg_text'exp>" as {
        // do nothing
    };

};




define <check_later_then1020041'action> "run if version 1020041 <any>" as computed{
    if str_split(global.sn_version_string(),".")[0].as_a(uint)*10000+str_split(global.sn_version_string(),".")[1].as_a(uint)*100+str_split(str_split(global.sn_version_string(),".")[2],"-")[0].as_a(uint) > 102041 {
        result = <any>;
    } else {
        result = "";
    };
};

'>

