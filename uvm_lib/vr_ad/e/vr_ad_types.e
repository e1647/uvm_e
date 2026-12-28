## UVC MSI mode checksum: 3363080438
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_types.e

Title       : Register model - Type definitions

Created     : 2003

Description : This file contains type definitions for the registers and 
              memory package.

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

#ifndef VR_AD_ADDRESS_WIDTH {
   define      VR_AD_ADDRESS_WIDTH       32;      // Address width
};
#ifndef VR_AD_DATA_WIDTH {
   define      VR_AD_STANDARD_DATA_WIDTH; 
   define      VR_AD_DATA_WIDTH          32;      // Data width
};

//These are the defines for the on-demand/on-setup mode of the register
//static_info field. When on-demand mode is set, static_info is NULL after
//generation, and is created on demand when the register is accessed.
//For backward compatibility, there are macros which translate 
//static_info.<access> to get_static_info().<access>, and in some cases,
//(e.g. reset_value) from static_info.<field> to me.<field>
#ifndef VR_AD_ON_DEMAND_STATIC_INFO {
    #ifndef VR_AD_ON_SETUP_STATIC_INFO {
        //#define VR_AD_ON_DEMAND_STATIC_INFO;
    };
};

#ifndef VR_AD_ON_SETUP_STATIC_INFO {
    #ifndef VR_AD_ON_DEMAND_STATIC_INFO {
        #define VR_AD_ON_SETUP_STATIC_INFO;
    };
};

type vr_ad_reg_file_kind :       [NONE];          // Register file name
type vr_ad_reg_kind:             [NONE];          // Register name
type vr_ad_map_kind:             [MAP];           // Map name
type vr_ad_mem_kind:             [RAM];           // Mem name
type vr_ad_addr_t:               uint(bits:VR_AD_ADDRESS_WIDTH);
type vr_ad_size_t:               uint(bits:VR_AD_ADDRESS_WIDTH+1);	
type vr_ad_data_t:               uint(bits:VR_AD_DATA_WIDTH);	
type vr_ad_rw_t:                 [READ, WRITE] (bits : 4);   // Transaction direction
type vr_ad_op_mode:              [REG, MEM];      // operation mode
type vr_ad_indirect_mode:        [DIRECT, INDIRECT]; // indirect mode
type vr_ad_addr_int:             int(bits:VR_AD_ADDRESS_WIDTH+1);
type vr_ad_data_int:             int(bits:VR_AD_DATA_WIDTH+1);
type vr_ad_space_kind:           [NONE, MEM, IO, CONFIG];
type vr_ad_field_attribute_t :   [NONE,
   RW,    // Read Write 
   R,     // Read Only
   W,     // Write Only
   RW1C,  // Read, Write 1 Clears the the field
   RC,    // Clears the register after read. Write is as usual
   RW1S,  // Read Write 1 Set, does not clear bits on 0
   W1T,   // write toggle
   RWo,   // Write once, read as is usual
   Wo,    // Write once, no read
   UM,    // User defined mask, set by the [set|get]_[r|w]mask methods 
   OFF    // No read and no write
   ];
type vr_ad_mem_obj_kind :        [NONE];
type vr_ad_mem_default_value_t : [ZERO, RANDOM];
type vr_ad_access_t :            [UPDATE, FETCH, COMPARE];
'>

