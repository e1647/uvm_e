## UVC MSI mode checksum: 2486952589
File name   : vr_ad_reg_policies_imp.e

Title       : Register model - Register implementation 

Created     : 2012

Description : This file contains the implementation of the register access policies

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


extend vr_ad_reg_field_info {
    fld_type      : rf_type;
    attr_updated  : bool;
    
    //this field mask is legacy code (added before version 12.2)
    is_old_mask():bool is {
        result = 
          fld_mask in [NONE,W,WS,RW,RWS,RC,RCS,R,RS,RW1C,RW1CS,RW1S,RW1SS,W1T]
          and initial_fld_mask in [NONE,W,WS,RW,RWS,RC,RCS,R,RS,RW1C,RW1CS,RW1S,RW1SS,W1T];
    };        
    
    get_field_write_data_according_to_policy(read_data:vr_ad_data_t,
                                             ndata:vr_ad_data_t):vr_ad_data_t is {
        if fld_mask in [NONE,W,WS,RW,RWS,RC,RCS,RWo,Wo] {
            return ndata;
        } else if fld_mask in [R,RS,OFF] {
            return read_data;
        } else if fld_mask in [RW1C,RW1CS] {
            //RW1C clears read_data bits on ndata 1 bits, keeps the same
            //read_data bits otherwise
            return read_data & (~ndata);
        } else if fld_mask in [RW1S,RW1SS] {
            //RW1S keeps read_data bits on ndata zero bits, sets to 1
            //otherwise
            return read_data | ndata;
        } else if fld_mask in [W1T] {
            //W1T toggles read_data bits on ndata one bits, keeps read_data
            //bits otherwise
            return (read_data & (~ndata)) | ((~read_data) & ndata);
        } else {
            error("Unrecognized field mask. For new user access policies, this method should be extended and implemented properly.");
        };            
    };  
    
    get_field_read_data_according_to_policy(default_data:vr_ad_data_t,
                                            read_data:vr_ad_data_t):vr_ad_data_t is {
        if fld_mask in [W,WS,Wo,OFF] {
            //write only register - return the default data
            return default_data;
        } else if fld_mask in [NONE,RW,RWS,RC,RCS,R,RS,RW1C,RW1CS,RW1S,RW1SS,W1T,RWo] {
            return read_data;
        } else {
            error("Unrecognized field mask. For new user access policies, this method should be extended and implemented properly.");
        };            
    };  
};

extend UM'fld_mask vr_ad_reg_field_info {
    rmask:vr_ad_data_t;
    wmask:vr_ad_data_t;
    
    set_rmask(m:vr_ad_data_t) is {
        rmask = m;
    };
    
    set_wmask(m:vr_ad_data_t) is {
        wmask = m;
    };
    
    init() is also {
        rmask = ~0;
        wmask = ~0;
    };
    
    get_field_write_data_according_to_policy(read_data:vr_ad_data_t,
                                             ndata:vr_ad_data_t):vr_ad_data_t is only {
        result = (read_data & ~wmask) | (ndata & wmask);
    };
    
    get_field_read_data_according_to_policy(default_data:vr_ad_data_t,
                                            read_data:vr_ad_data_t):vr_ad_data_t is only {
        result = (default_data & ~rmask) | (read_data & rmask);
    };
};

//overriding of post_access hook - in this case, change of attribute for the write-once
//attributes
extend vr_ad_reg_field_info {
    post_access(direction: vr_ad_rw_t) is first {
        if direction == WRITE {
            if fld_mask == RWo {
                //write once - the field becomes read only
                prev_fld_mask = RWo;
                fld_mask = R;
            } else if fld_mask == Wo {
                //write once - no more read/write access
                prev_fld_mask = Wo;
                fld_mask = OFF;
            };
        };
    };
};

extend vr_ad_reg_base {
    //handle old policies in a backward compatible way
    uses_only_old_masks():bool is {
        result = get_fields_info().and_all(it.is_old_mask());
    };
};
'>
