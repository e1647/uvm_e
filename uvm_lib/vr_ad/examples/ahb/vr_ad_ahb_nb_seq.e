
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
package vr_ahb;


struct vr_ahb_burst_info {
    burst_size  : vr_ahb_transfer_size;
    burst_kind  : vr_ahb_burst_kind;
    burst_faddr : vr_ahb_address;
    burst_data  : list of vr_ahb_data;
    burst_incr_size : uint;
};

    
    
extend vr_ahb_master_seq {
   -- ==========================================================================
   -- Reads data from 'address' using a burst of kind 'b_kind'.
   -- Returns before the burst is over, so it does not loose one IDLE cycle
   -- after burst.
   -- Use this TCM within the 'body' TCM.
   
   -- ==========================================================================
    
    vr_ad_non_blocking_read (b_info : vr_ahb_burst_info) @driver.clock is {

        var address: vr_ahb_address = b_info.burst_faddr;
        var b_kind: vr_ahb_burst_kind = b_info.burst_kind;
        var  size: vr_ahb_transfer_size = b_info.burst_size;    
        
        if (not check_burst_validity(address,b_kind,size)) {
            if ((b_info.burst_faddr % (1<<size.as_a(uint))) != 0) {
                error("non_blocking_read() method ",
                      "received address that was not aligned with the size",
                      "\nmethod parameters:",
                      "\nAddress: ",address,
                      "\nSize: ",size);
            } else {
                error("non_blocking_read() method ",
                      "received parameters that do not support the ",
                      "AHB protocol (will cross a 1K boundary)",
                      "\nmethod parameters:",
                      "\nAddress: ",address,
                      "\nBurst kind: ",b_kind,
                      "\nSize: ",size);
            };
        };
        
        do burst keeping {		-- create a READ burst
            .kind == b_kind;
            .direction == READ;
            .first_address == address;
            .kind == INCR => .gen_address_first == TRUE;
            .kind == INCR => .incr_size == b_info.burst_incr_size;
            .size == size;
            .transmit_delay == 0;
           // .delay == 0;
        };
        
    }; -- non_blocking_read()
  
   -- ==========================================================================
   -- Writes 'data' to 'address' using a 'b_kind' burst.
   -- Returns before the burst is over, so it does not loose one IDLE cycle
   -- after burst. 
   -- Use this TCM within the 'body' TCM
   -- ==========================================================================
   vr_ad_non_blocking_write(address: vr_ahb_address, 
         data: list of vr_ahb_data, 
         b_kind: vr_ahb_burst_kind,
         size: vr_ahb_transfer_size) @driver.clock is {
      
      if(not check_burst_validity(address, b_kind, size)) {
         if((address%(1<<size.as_a(uint))) != 0) {
            error(
               "non_blocking_write() method ",
               "received address that is not aligned with the ",
               "size:",
               "\nAddress: ",address,
               "\nSize: ", size);
         } else {
            error(
               "write() method received parameters that are not supportted in ",
               "the AHB protocol (will cause a cross of a 1K boundary):",
               "\nAddress: ", address,
               "\nBurst kind: ", b_kind,
               "\nSize: ", size);
         };
      };
       
      
      if(not check_write_data_validity(data, b_kind, size)) {
         error(
            "non_blocking_write() method received data that does not satisfy some ",
            "parameters. The size of the data list should be according to the ",
            "number of transfers in the burst and the value of each element ",
            "should not be more than the maximum data size (e.g if the size is",
            " BYTE each element should not be more than 255):",
            "\nData: ", data,
            "\nBurst kind: ", b_kind,
            "\nSize: ", size);
      };

      
      do burst keeping {
         .kind == b_kind;
         .direction == WRITE;
         .first_address == address;
         .data == data;
         .size == size;
         .transmit_delay == 0;
         // .delay == 0;
      };

   };-- non_blocking_write()
 }; //

'>
