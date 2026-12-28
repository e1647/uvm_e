## UVC MSI mode checksum: 436943078
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_all_files.e

Title       : Register package - main defines and imports

Created     : 2012

Description : Top files of the register package, directly imported by the
              vr_ad_top.e file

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

define VR_AD_VERSION_6_1;
define VR_AD_VERSION_6_1_1;
define VR_AD_VERSION_2_0_OR_LATER;
define VR_AD_VERSION_2_1_OR_LATER;
define VR_AD_VERSION_2_2_OR_LATER;
define VR_AD_VERSION_2_3_OR_LATER;
define VR_AD_VERSION_2_4_OR_LATER;
define VR_AD_VERSION_6_1_OR_LATER;
define VR_AD_VERSION_6_1_1_OR_LATER;
define VR_AD_VERSION_10_2_OR_LATER;
define VR_AD_VERSION_11_1_OR_LATER;
define VR_AD_VERSION_12_1_OR_LATER;
define VR_AD_VERSION_12__OR_LATER;

#ifndef VR_AD_NO_CONST_WHEN {
    #define VR_AD_CONST_WHEN;
};



// In future release, make this the default:
//    define as const the kind field of all vr_ad types 
//    #define VR_AD_CONST_WHEN_ALL;


import vr_ad_types;
import vr_ad_static_info_macro;

// Before 15.1 : cannot use Specman's native sets, should use vr_set
#ifndef SPECMAN_VERSION_15_10_OR_LATER {
   #define VR_AD_USE_VR_SET;
   import vr_sets/e/vr_sets_top;
};


#ifdef VR_AD_USE_VR_SET {
  import vr_sets/e/vr_sets_top;
};

import vr_ad_api;
import vr_ad_sequence_h;
import vr_ad_internal_api;
import vr_ad_sets;
import vr_ad_mem_api;
import vr_ad_msg_config.e;
import vr_ad_imp;
import vr_ad_reg_policies_imp;
import vr_ad_reg_imp;
import vr_ad_reg_backdoor_imp;
import vr_ad_map_imp;
import vr_ad_sequence;
import vr_ad_vt;
import vr_ad_predefined_seq;
import vr_ad_macro;
import vr_ad_mem_imp;
import vr_ad_mem_obj;
import vr_ad_mem_vt;


#ifdef  SPECMAN_VERSION_12_20_OR_LATER {
    import vr_ad_uvm_api;
};


#ifdef  SPECMAN_VERSION_13_20_OR_LATER {
    import vr_ad_ml;
};

#ifdef VR_AD_NO_CONST_WHEN {
extend sys {
    init() is also {
        sn_notify(DEPR_UVM_VR_AD_CONST_WHEN, NULL);
    };
};
  
};

#ifdef VR_AD_ON_SETUP_STATIC_INFO {
extend sys {
    init() is also {
        sn_notify(DEPR_UVM_VR_AD_STATIC_INFO, NULL);
    };
};
      
};
'>
