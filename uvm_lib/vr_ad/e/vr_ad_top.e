## UVC MSI mode checksum: 3844291477
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_top.e

Title       : Register package - top file

Created     : 2003

Description : Top file of the register package.

Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2011 Cadence Design Systems, Inc.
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
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

  
<'
  

package vr_ad;

define VR_AD_VERSION_13_20_024_S;

import vr_ad_all_files.e;



#ifndef VR_AD_LOAD_NOT_COMPILED {
extend sys {
    init() is also {
        if not rf_manager.get_module_by_name("vr_ad_top").is_compiled() {
            warning("NOTE: For performance enhancement it is recommended to ",
                    "compile vr_ad rather than load.",
                    "\nTo ignore this warning, define VR_AD_LOAD_NOT_COMPILED ", 
                    " before loading vr_ad_top");
        };
    };
};
};
'>
