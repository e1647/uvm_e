~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_reg_def_example.e
Title       : Register definitions
Created     : 2003
Description : 
            : Example of defining the (DUT shadow) registers.
            : The syntax of the "reg_def" macro is:
            :  reg_def register-name,reg_file-name,address,write-mask,reset-value {
            :     <block of fields and constraints of the specific register>
            : };
            :
            :  The parameters reg_file-name and address are optional.
            :
            : This example defines two register files - XCORE and ACTIVE_XBUS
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
type vr_ad_tx_mode_frame_kind : [DATA,MESSAGE,A,B](bits:2);

// XCORE register file
//--------------------
extend vr_ad_reg_file_kind : [XCORE];
extend XCORE vr_ad_reg_file {
   keep soft size == 256;
};

// VR_AD_TX_DATA
reg_def  VR_AD_TX_DATA  XCORE  8'h00 { 
   reg_fld data       : uint(bits:8) : RW : 0 : cov;
   set_static_info() is {
      set_compare_mask(0);
   };
};

// VR_AD_TX_MODE
reg_def  VR_AD_TX_MODE  XCORE  8'h01 { 
   reg_fld resv       : uint(bits:4) : RW : 0;                    // bits[7:4]
   reg_fld frame_kind : vr_ad_tx_mode_frame_kind : RW : A : cov;  // bits[3:2]
   reg_fld dest       : uint(bits:2) : RW : 0;                    // bits[1:0]
  
   set_static_info() is {
      set_compare_mask(0);
   };
};

// VR_AD_RX_DATA
reg_def  VR_AD_RX_DATA  XCORE  8'h02 { 
   reg_fld data        : uint(bits:8) : RW : 0;
};

// VR_AD_RX_MODE
reg_def  VR_AD_RX_MODE  XCORE  8'h03 { 
   reg_fld resv       : uint(bits:2) : RW : 0;                 // bits[7:6]
   reg_fld valid_frame: uint(bits:1) : RW : 0 : cov;           // bits[5:4]
   reg_fld par_err    : uint(bits:1) : RW : 0 : cov;           // bits[3:3]
   reg_fld frame_kind : uint(bits:2) : RW : 0 : cov;           // bits[2:2]
   reg_fld dest       : uint(bits:2) : RW : 0 : cov;           // bits[1:0]
};


// ACTIVE_XBUS register file
//--------------------------
 
extend vr_ad_reg_file_kind: [ACTIVE_XBUS];

// Creating only a register type, without instantiating it inside 
// a register-file. Multiple instances of this register type will be
// added later to the register-file
reg_def VR_AD_XBUS_ADDR { 
   // Custom Fields
   reg_fld a_type    : bool          : RW : FALSE;             // bits[31:31]
   reg_fld addr      : uint(bits:31) : RW : 0;                 // bits[30:0]
};

reg_def VR_AD_XBUS_DATA ACTIVE_XBUS  32'h00000002c { 
   // Custom Fields
   reg_fld d_type  : bit           : RW : 0 : cov;             // bits[31:31]
   reg_fld data    : uint(bits:31) : RW : 0;                   // bits[30:0]
};

// Instantiate multiple copies of "xbus_addr" registers
extend ACTIVE_XBUS vr_ad_reg_file {
   !vr_ad_xbus_addr_regs : list of VR_AD_XBUS_ADDR vr_ad_reg;
    
   keep size == 128;
   post_generate() is also {
      var reg : VR_AD_XBUS_ADDR vr_ad_reg;
      for i from 1 to 4 {
         gen reg;
         vr_ad_xbus_addr_regs.add(reg);
         add_with_offset(i*reg.get_size(),reg);
      };
   };
};

// Register Descriptions
//----------------------
// VR_AD_TX_DATA
extend VR_AD_TX_DATA vr_ad_reg {
   set_static_info() is also {
      static_info.description = 
      "Writing a byte to this register causes that byte to be \
transmitted on the XSerial port. It is illegal to write \
to this register without first reading from it and getting \
bit 0 = 0. Attempting to do this results in a bus error. \
Reading this register returns a flag in bit 0 (all other \
bits return 0). If the flag is 1, then the port is busy and \
a further byte cannot yet be sent. If the flag is 0, then \
the port is not busy and it is safe to write to this \
register."
   };
};

// VR_AD_TX_MODE
extend VR_AD_TX_MODE vr_ad_reg {
   set_static_info() is also {
      static_info.description = 
      " Bits 0-1 of this register form the Destination address of \
subsequently transmitted frames.\n \
Bits 2-3 of this register form the frame_kind of \
subsequently transmitted frames.\n \
Bits 4-7 are unused and return 0 on reads.\n They should \
always be written as 0 for future compatibility \
This register can be written to and read from.";
   };
};
  
// VR_AD_RX_DATA
extend VR_AD_RX_DATA vr_ad_reg {
   set_static_info() is also {
      static_info.description =
      "If bit 5 of register 3 is 1, then reading this register \
returns the least significant 8 bits of the frame payload. \n \
It is illegal to read this register without first reading \
the RX mode register and getting bit 5 = 1. Attempting to \
do this results in a bus error. \n \
Reading this register causes the information in both this \
register and in register 3 to be discarded and also causes \
bit 5 of register 3 to be cleared to 0. When the next frame \
is received, both registers will be updated with the new \
frame information and bit 5 of register 3 will be set to 1 again. \n \
Writing to this register causes a bus error.";
   };
};

// VR_AD_RX_MODE
extend VR_AD_RX_MODE vr_ad_reg {
   set_static_info() is also {
      static_info.description =
      "Bits 0-1 of this register form the Destination address of \
the most recently received frame. \n \
Bits 2-3 of this register form the Frame_kind of the most \
recently received frame. \n \
Bit 4 of this register is 1 if the most recently received \
frame has a parity error or 0 if it does not. \n \
Bit 5 of this register is 1 if registers 2 and 3 contain a  \
valid frame. \n \
Bits 6-7 are unused and return 0 on reads. \
Writing to this register causes a bus error.";
    };
};
'>
