## UVC MSI mode checksum: 3837721234
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_predefined_seq.e

Title       : Predefined vr_ad sequences

Created     : 2003

Description : Implementing these sequnces:
            :     SIMPLE vr_ad_sequence
            :         Access one register
            :         Constraintable fields:
            :           reg_data  : vr_ad_data_int; Default value : random
            :           reg_addr  : vr_ad_addr_int; Default value : the address of reg_kind 
            :           reg_kind  : vr_ad_reg_kind; Default value : the register in reg_addr
            :           direction : vr_ad_rw_t;     Default value : random
            :
            : Sequence accessing all registers in one register file.
            : In al trhese sequnces, constraintable fields:
            :           reg_file  : vr_ad_reg_file;          Default value : random
            :           skip_regs : list of vr_ad_reg_kind;  Default value : empty
            :           check     : bool;                    Default value : TRUE //TBD
            :           order     :                          Default value: ASCENDING
            :                           ASCENDING: from lowest address, 
            :                        or DESCENDING: from highst address, 
            :                        or RANDOM
            :
            :     VR_AD_READ_ALL_REGS
            :         
            :     VR_AD_WRITE_AND_READ_A_REG
            :         
            :     VR_AD_WRITE_AND_READ_ALL_REGS
            :        
            :        
Notes       :
// ----------------------------------------------------------------------------
//----------------------------------------------------------------------
//   Copyright 2013 Cadence Design Systems, Inc.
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

extend SIMPLE vr_ad_sequence {   
   reg_data  : vr_ad_data_int;
       keep soft reg_data == UNDEF;
   reg_addr  : vr_ad_addr_int;
   reg_kind  : vr_ad_reg_kind;
       keep soft reg_addr == UNDEF;
       // If address was not contstrained, default is random
       // register kind that exist in the address map
       keep value(reg_addr == UNDEF) => 
            soft reg_kind in driver.addr_map.get_all_regs().kind;
       // If address was constrained,register kind is determined by
       // the address
       keep value(reg_addr != UNDEF) => 
            soft reg_kind == driver.addr_map.get_reg_by_address(reg_addr).kind;
   direction : vr_ad_rw_t;
    
   body() @driver.clock is only {
      var temp_reg : vr_ad_reg;
      // Static_item should point to the exact register instance
      // that we will write into.
       if static_item is not a vr_ad_reg {
           if reg_addr == UNDEF {
               var search_from : vr_ad_group = driver.addr_map;
               if static_item is a vr_ad_group (g) {
                   search_from = g;
               };
               var tmp_reg : vr_ad_reg;
               gen tmp_reg keeping {
                   it in search_from.get_all_regs().all(.kind == reg_kind);
               };
               static_item = tmp_reg;
           } else {
               static_item = driver.addr_map.get_reg_by_address(reg_addr);
           };
       };
       
      
       if reg_data == UNDEF {
           gen temp_reg keeping {
               .kind == reg_kind;
           };
       } else {
           temp_reg = new vr_ad_reg with {
               .kind = reg_kind;
           };
           temp_reg.write_reg_raw(0,reg_data,0xffffffff);
       };
       
       // update fields, based on the static_item
       if static_item is a vr_ad_reg (r) {
           temp_reg.packing_mode = r.packing_mode;
           temp_reg.copy_static_info(r);
       };
       
       do op keeping {
           .reg == temp_reg;
           reg_addr != UNDEF => .address == reg_addr;
           .direction == direction;
       };
       if direction == READ {
           reg_data = op.reg.read_reg_val();
       };
   };
};

'>



<'
type vr_ad_access_order    : [ASCENDING, DESCENDING, RANDOM];
type vr_ad_access_kind     : [READ, WRITE_READ, RESET];
extend vr_ad_sequence_kind : [VR_AD_ALL_REGS_IN_FILE];

extend vr_ad_sequence {  
    keep soft kind != VR_AD_ALL_REGS_IN_FILE;
};

extend VR_AD_ALL_REGS_IN_FILE vr_ad_sequence {  
    order        : vr_ad_access_order;       // RANDOM, ASCENDING, DESCENDING;
    access_kind  : vr_ad_access_kind;
    reg_file     : vr_ad_reg_file;           // Reg file to access
    skip_regs    : list of vr_ad_reg_kind;   // Registers to skip, not access
    check        : bool;
    
    keep soft check == TRUE;
    keep soft skip_regs is empty; 

    body() @driver.clock is {
       
        var row_regs     : list of vr_ad_reg;
        var all_regs     : list of vr_ad_reg;
        var idx_list     : list of uint;
        
        if reg_file != NULL {
            row_regs = reg_file.get_all_regs();
            for each (r) in row_regs {
                if skip_regs.has(it == r.kind) {
                } else {
                    all_regs.add(r);
                };
            };
        } else {
            return;
        };
        
        
        for i from 0 to all_regs.size() -1 {
            idx_list.add(i);
        };
                
        // Set the access order
        var my_order  : list of uint;
        if order == RANDOM {
            // Generate a permutation of the registers
            gen my_order keeping {
                it.is_a_permutation(read_only(idx_list));
            }; 
        } else  if order == ASCENDING {
            my_order = idx_list;
        } else {
            my_order = idx_list.reverse();
        };
        
      
        for each (idx) in my_order {
            case access_kind {
                READ : { 
                    do op keeping {
                        .static_item == read_only(all_regs[idx]);
                        .direction == READ;
                        .reg == read_only(all_regs[idx]);
                        .backdoor == backdoor;
                    };
                };
                WRITE_READ : { 
                    do op keeping {
                        .static_item == read_only(all_regs[idx]);
                        .direction == WRITE;
                        .reg == read_only(all_regs[idx]);
                        .backdoor == backdoor;
                    };
                    
                    do op keeping {
                        .static_item == read_only(all_regs[idx]);
                        .direction == READ;
                        .backdoor == backdoor;
                        .reg == read_only(all_regs[idx]);
                        .backdoor == backdoor;
                    };
                };
                RESET : {
                    read_only(all_regs[idx]).reset(); 
                };
            }; // case
        }; // for each
    }; // body
};
'>

Sequences Library

<'
extend vr_ad_sequence_kind: [VR_AD_READ_ALL_REGS];
extend vr_ad_sequence {  
    keep soft kind != VR_AD_READ_ALL_REGS;
};
extend VR_AD_READ_ALL_REGS vr_ad_sequence { 
    order        : vr_ad_access_order;       // RANDOM, ASCENDING, DESCENDING;
      keep soft order == ASCENDING;
    reg_file     : vr_ad_reg_file;           // Reg file to access
      keep soft reg_file in driver.addr_map.get_all_reg_files();
    skip_regs    : list of vr_ad_reg_kind;   // Registers to skip, not access
      keep soft skip_regs is empty; 
    check        : bool;
      keep soft check == TRUE;

    !access_all : VR_AD_ALL_REGS_IN_FILE vr_ad_sequence;
      
    body() @driver.clock is {
        do access_all keeping {
            .access_kind == READ;
            .order == order;
            .reg_file == reg_file;
            .skip_regs == skip_regs;
            .backdoor == backdoor;
            .check == check;
        };
    };
 };
'>

<'
extend vr_ad_sequence_kind: [VR_AD_WRITE_AND_READ_ALL_REGS];
extend vr_ad_sequence {  
    keep soft kind != VR_AD_WRITE_AND_READ_ALL_REGS;
};
extend VR_AD_WRITE_AND_READ_ALL_REGS vr_ad_sequence { 
    order        : vr_ad_access_order;       // RANDOM, ASCENDING, DESCENDING;
      keep soft order == ASCENDING;
    reg_file     : vr_ad_reg_file;           // Reg file to access
      keep soft reg_file in driver.addr_map.get_all_reg_files();
    skip_regs    : list of vr_ad_reg_kind;   // Registers to skip, not access
      keep soft skip_regs is empty; 
    check       : bool;
      keep soft check == TRUE;

    !access_all : VR_AD_ALL_REGS_IN_FILE vr_ad_sequence;
      
    body() @driver.clock is {
        do access_all keeping {
            .access_kind == WRITE_READ;
            .order == order;
            .reg_file == reg_file;
            .skip_regs == skip_regs;
            .check == check;
        };
    };
 };
'>

<'
extend vr_ad_sequence_kind: [VR_AD_WRITE_AND_READ_A_REG];
extend vr_ad_sequence {  
    keep soft kind != VR_AD_WRITE_AND_READ_A_REG;
};
extend VR_AD_WRITE_AND_READ_A_REG vr_ad_sequence { 
    reg_kind   : vr_ad_reg_kind;     
      keep soft reg_kind == NONE;
    check      : bool;
    keep soft check == TRUE;
    !reg       : vr_ad_reg;
    
    
    body() @driver.clock is {
        var all_regs : list of vr_ad_reg;
        all_regs = driver.addr_map.get_all_regs();            
        if reg_kind == NONE { 
            gen reg keeping {
                it in all_regs;
            };
        } else {
            gen reg keeping {
                it in all_regs.all(.kind == reg_kind);
            };
        };
        if reg == NULL {
            error("VR_AD_WRITE_AND_READ_A_REG failed generating a random register to access");
        };
        
        do op keeping {
            .static_item == reg;
            .direction == WRITE;
            .reg == reg;
            .backdoor == backdoor;
        };
        
        if check {
            var written_data := reg.get_cur_value();
        };
        
        do op keeping {
            .static_item == reg;
            .direction == READ;
            .reg == reg;
            .backdoor == backdoor;
        };
    };
};
'>


<'
extend vr_ad_sequence_kind: [VR_AD_RESET_ALL_REGS];
extend vr_ad_sequence {  
    keep soft kind != VR_AD_RESET_ALL_REGS;
};
extend VR_AD_RESET_ALL_REGS vr_ad_sequence { 
    order        : vr_ad_access_order;       // RANDOM, ASCENDING, DESCENDING;
      keep soft order == ASCENDING;
    reg_file     : vr_ad_reg_file;           // Reg file to access
      keep soft reg_file in driver.addr_map.get_all_reg_files();
    skip_regs    : list of vr_ad_reg_kind;   // Registers to skip, not access
      keep soft skip_regs is empty; 
     
    !access_all : VR_AD_ALL_REGS_IN_FILE vr_ad_sequence;
      
    body() @driver.clock is {
        do access_all keeping {
            .access_kind == RESET;
            .order == order;
            .reg_file == reg_file;
            .skip_regs == skip_regs;
        };
    };
 };
'>
