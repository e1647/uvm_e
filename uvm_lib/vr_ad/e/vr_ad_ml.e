## UVC MSI mode checksum: 1067988062
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_ml.e

Title       : TLM2 interface to the vr_ad data 

Created     : 2014

Description : This file contains implementation of vr_ad TLM1 and TLM2 api 
              
  
             Using TLM1 transport. Items passed:

               vr_ad_ml_request: 
                    Requested data (asdress, size, within which memory map...)
  
               vr_ad_ml_response:
                    The retrieved / read data
  
  
              For using the features, these have to be connected to the SV/SC ports:
  
  
                    getting data from the e model, in specified memory at
                    specified address
  
                        sys.vr_ad_tlm_if.get_mem_data : in (external calling vr_ad)
                        tlm_nonblocking_transport
  
                    getting data from the e model, of specified register

                        sys.vr_ad_tlm_if.get_reg_value: in (external calling vr_ad)
                        tlm_nonblocking_transport
  
  
  
                    requesting the vr_ad to perform read/write access to the DUT
  
                        sys.vr_ad_tlm_if.rw_mem_data:in (external calling vr_ad)
                        tlm_blocking_transport

  
  
                    requesting the vr_ad to perform read/write access to the DUT

                        sys.vr_ad_tlm_if.rw_reg_value:in (external calling vr_ad)
                        tlm_blocking_transport
  
  
                    vr_ad passing requetss for read/read to external
  
                        sys.vr_ad_tlm_if.send_to_external : out (vr_ad calling external)
                        tlm_blocking_transport
  
  
                    external component updating the vr_ad model, specified memory at
                    specified address

                        sys.vr_ad_tlm_if.put_mem_data : in (external calling vr_ad)
                        tlm_nonblocking_put
  
                    external component updating the vr_ad model, specific register
  
                        sys.vr_ad_tlm_if.put_reg_value: in (external calling vr_ad)
                        tlm_nonblocking_put                                 
            
Notes       :
//----------------------------------------------------------------------------
//----------------------------------------------------------------------------
//   Copyright 2014 Cadence Design Systems, Inc.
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

struct vr_ad_ml_request {
    %direction : vr_ad_rw_t;
    %address   : uint(bits:32);
    %name_path : string;
    %size      : uint;
    %data      : list of byte; // relevant in put/write access
};

type vr_ad_tlm_res : [VR_AD_FAIL,             // General fail, don't know reason 
                      VR_AD_ACCESS_OK,        // OK
                      VR_AD_BUS_ACCESS_FAIL,  // Error while read/write the bus 
                      VR_AD_REG_NOT_FOUND     // Reg path as provided by caller - not found 
                      ] (bits : 4);

struct vr_ad_ml_response {
    %size      : uint;
    %data      : list of byte;
    %res       : vr_ad_tlm_res;
};


unit vr_ad_tlm_if {
    // get mem data
    !all_maps      : list of vr_ad_map;
    !all_reg_files : list of vr_ad_reg_file;
    
    // Proxy to external drive
    proxy_driver   : vr_ad_proxy_driver is instance;
      
    // Sequence driver handling read/write requests
    !driver        : vr_ad_sequence_driver;


    //=================
    // Monitoring:
    //
    //=================

    // 
    // External monitors getting data from vr_ad
    // 
    
    //
    // Fetch the data in the specified address in the shadow model. 
    // trans fields: name_path  - name od the map
    //               address    - addres to fetch
    //               data       - content of memory in specified addres
    
    get_mem_data  : in interface_port of tlm_nonblocking_transport
                                      of (vr_ad_ml_request, vr_ad_ml_response )
                                      using suffix=_get_mem is instance;
    
    
    get_reg_value : in interface_port of tlm_nonblocking_transport
                                      of (vr_ad_ml_request, vr_ad_ml_response )
                                      using suffix=_get_reg is instance;
    
    
    keep bind(get_mem_data,  empty);
    keep bind(get_reg_value, empty);


    // Ports implementation
    //
    
    // get mem:
    //
    // Update res.data with current data at req.address

    nb_transport_get_mem(req : vr_ad_ml_request,
                         res : *vr_ad_ml_response) : bool is {
        
        result = TRUE;
        res = new;
        res.res = VR_AD_FAIL;
        var data : vr_ad_data_t;
        var map_kind : string;
                
        for each (m) in all_maps {
            if req.name_path == "VR_AD_ROOT" or
              req.name_path ~ m.get_kind_string() {
                map_kind = m.get_kind_string();
                res.data = m.fetch(req.address, req.size);
                res.res = VR_AD_ACCESS_OK;
                break;
            };  
        };
        
        // Fill with 0, to required length
        res.data.resize(req.size, TRUE, 0, TRUE);
        msg_info(HIGH, append("VR_AD Mixed Language API: Data of address ",
                              req.address, " in map ", map_kind, 
                              " is ", res.data));      
    };
        
 
    // get reg:
    //
    // Fetch the value of the specified register, from the shadow mode. 
    // data container fields: name_path     - either full e path of the register ("sys.env.reg_file.reg_0"),
    //                                     or name of file and reg ("MY_REGS REG_0")
    //                        data       - value of register in the shadow model
    //
    // e.g. : value of 0x12345678, results with the list:
    // [0] == 78, [1] == 56, [2] == 34, [3] == 12 

    nb_transport_get_reg(req : vr_ad_ml_request,
                         res : *vr_ad_ml_response) : bool is {
    
        result = TRUE;
        res = new;
        res.res = VR_AD_FAIL;
        var data : vr_ad_data_t;

        var vh := rf_manager.eval_exp_string(req.name_path);
        if vh != NULL {
            // got the full path to the register
            var s : any_struct;
            s = vh.get_value().unsafe();
            if s is a vr_ad_reg (r) {
                data = r.get_cur_value();
                res.res = VR_AD_ACCESS_OK;
            } else {
                res.res = VR_AD_REG_NOT_FOUND;
                error(req.name_path, " is not a register");
            };
        } else {
            // Got the kind of the reg file and register to access
            // Find its instance
            var names := str_split(req.name_path, " ");
            if names.size() != 2 {
                error_reg_input();
            };
            var file_kind := names[0];
            var reg_kind := names[1];
            for each vr_ad_reg_file starting from sys {
                if it.kind.to_string() == file_kind {
                    var r := it.get_reg_by_kind(reg_kind.as_a(vr_ad_reg_kind));
                    if r == NULL {
                        res.res = VR_AD_REG_NOT_FOUND;
                        error_reg_input();
                    };
                    data = r.get_cur_value(); 
                    res.res = VR_AD_ACCESS_OK;
                };            
            };
        };
        
        // from vr_ad_data_t to list of byte
        res.data = pack(packing.low, data);
        // Fill with 0, to required length
        res.data.resize(req.size, TRUE, 0, TRUE);
        msg_info(HIGH, append("VR_AD Mixed Language API: Value of ", 
                              req.name_path, " is ", data));  
    };
    
 
    
    //=================
    // Monitoring:
    //
    //=================
    
    //
    // External monitors updating the vr_ad mode;
    //

    //
    // Fetch the data in the specified address in the shadow model. 
    // trans fields: name_path  - name od the map
    //               address    - addres to fetch
    //               data       - content of memory in specified addres
    
    put_mem_data  : in interface_port of tlm_nonblocking_put
                                      of vr_ad_ml_request
                                      using suffix=_mem is instance;
    
    
    put_reg_value : in interface_port of tlm_nonblocking_put
                                      of vr_ad_ml_request
                                      using suffix=_reg is instance;
    
    
    keep bind(put_mem_data,  empty);
    keep bind(put_reg_value, empty);


    // Ports implementation
    //
    
    // put mem:
    //
    // Update the memroy at address req.address, with data in req.data

    try_put_mem(req : vr_ad_ml_request) : bool is {
        result = FALSE; // failed, unless succeed
        
        var map_kind : string;
                
        for each (m) in all_maps {
            if req.name_path == "VR_AD_ROOT" or
              req.name_path ~ m.get_kind_string() {
                map_kind = m.get_kind_string();
                m.update(req.address, req.data, {});
                result = TRUE;
                break;
            };  
        };
        
        msg_info(HIGH, append("VR_AD Mixed Language API: Address ",
                              req.address, " in map ", map_kind, 
                              " was udated with data ", req.data));      
    };
        
    can_put_mem() : bool is {
        result = TRUE;
    };
    ok_to_put_mem() : tlm_event is {
        assert(FALSE);
    };
    
    // get reg:
    //
    // Update the value of the register
    // e.g. : value of 0x12345678, results with the list:
    // [0] == 78, [1] == 56, [2] == 34, [3] == 12 

    try_put_reg(req : vr_ad_ml_request ) : bool is {
        result = FALSE; // failed, unless succeed
        
        var vh := rf_manager.eval_exp_string(req.name_path);
        if vh != NULL {
            // got the full path to the register
            var s : any_struct;
            s = vh.get_value().unsafe();
            if s is a vr_ad_reg (r) {
                r.update(0, req.data, {});
                result = TRUE;
            } else {
                error(req.name_path, " is not a register");
            };
        } else {
            // Got the kind of the reg file and register to access
            // Find its instance
            var names := str_split(req.name_path, " ");
            if names.size() != 2 {
                error_reg_input();
            };
            var file_kind := names[0];
            var reg_kind := names[1];
            for each vr_ad_reg_file starting from sys {
                if it.kind.to_string() == file_kind {
                    var r := it.get_reg_by_kind(reg_kind.as_a(vr_ad_reg_kind));
                    if r == NULL {
                        error_reg_input();
                    };
                    r.update(0, req.data, {});
                    result = TRUE;
                };            
            };
        };
                
        msg_info(HIGH, append("VR_AD Mixed Language API: Updated value of ", 
                              req.name_path, " to ", req.data));  
    };
    
 
    can_put_reg() : bool is {
        result = TRUE;
    };
    ok_to_put_reg() : tlm_event is {
        assert(FALSE);
    };
    
    //=================
    // Driving
    //
    //=================

    // Perform READ/WRITE to requested address
    //
    // Create vr_ad_operation, and pass to the vr_ad_sequence_driver.
    // It will pass to the default BFM sequence driver.
    rw_mem_data  : in interface_port of tlm_blocking_transport
                                      of (vr_ad_ml_request, vr_ad_ml_response )
                                      using suffix=_rw_mem is instance;
    rw_reg_value : in interface_port of tlm_blocking_transport
                                      of (vr_ad_ml_request, vr_ad_ml_response )
                                      using suffix=_rw_reg is instance;

 
    keep bind(rw_mem_data,  empty);
    keep bind(rw_reg_value, empty);

 
    transport_rw_mem(req : vr_ad_ml_request,
                     res : *vr_ad_ml_response) @sys.any is {
   
        var mem_op : MEM'op_mode vr_ad_operation;
        
        mem_op = new with {
            .source_location = source_location();;
            .address = req.address;
            .num_of_bytes = req.size; 
        };
        
        if req.direction == WRITE {
            mem_op.direction = WRITE;
            mem_op.data = req.data;
        } else {
            mem_op.direction = READ;
        };
    
        res = new;
        res.res = VR_AD_FAIL;

        // Pass the vr_ad_operation to the vr_ad sequence driver
        driver.execute_item(mem_op);  
        
        // Todo:
        // Make sure access on bus went ok
        // Meanwhile - assume it was
        res.res = VR_AD_ACCESS_OK;
        
        res.data.resize(0);
        if req.direction == READ {
            // from vr_ad_data_t to list of byte
            res.data = pack(packing.low, mem_op.data);
            // Fill with 0, to required length
            res.data.resize(req.size, TRUE, 0, TRUE);
        };
        msg_info(HIGH, append("VR_AD Mixed Language APIe: ",
                              req.direction == READ ? "Read " : "Wrote ",
                              mem_op.data, 
                              req.direction == READ ? " from " : " to ",
                              mem_op.address));
    };
    
  
    
    transport_rw_reg(req : vr_ad_ml_request,
                     res : *vr_ad_ml_response)  @sys.any is {
        
        var reg_op : REG'op_mode vr_ad_operation = create_reg_op(req);
        
        res = new;
        res.res = VR_AD_BUS_ACCESS_FAIL;
        
        // Pass the vr_ad_operation to the vr_ad sequence driver
        driver.execute_item(reg_op);    
        
        // Todo:
        // Make sure access on bus went ok
        // Meanwhile - assume it was
        res.res = VR_AD_ACCESS_OK;

        res.data.resize(0);
        if req.direction == READ {
            // Return the read data
            // from vr_ad_data_t to list of byte
            res.data = pack(packing.low, reg_op.get_reg().get_cur_value());
            // Fill with 0, to required length
            res.data.resize(req.size, TRUE, 0, TRUE);
        };
        msg_info(HIGH, append("VR_AD Mixed Language API: ",
                              req.direction == READ ? "Read " : "Wrote ",
                              reg_op.get_reg().get_cur_value(), 
                              req.direction == READ ? " from " : " to ",
                              reg_op.address)); 
        
    };
    
 
    
    //=================
    // External driver
    //
    //=================
    
    // vr_ad passing read/write requests to an external driver
    //
    
    send_to_external  : out interface_port of tlm_blocking_transport
                                 of (vr_ad_ml_request, vr_ad_ml_response )
                                 is instance;
    keep bind(send_to_external, empty);
          
    send_to_external_i(op : vr_ad_operation ) : vr_ad_ml_response @sys.any is {
        var data : list of byte = op.get_lob_data();
        var res : vr_ad_ml_response = new;
        res.res = VR_AD_FAIL;
        var req : vr_ad_ml_request = new with {
            .address = op.address;
            .size = data.size();
            .data = data.copy();
        };
        
        if op is a WRITE vr_ad_operation {
            req.direction = WRITE;
        } else {
            req.direction  = READ;
        };
        msg_transformed(HIGH, 
                        "VR_AD Mixed Language API: Convert vr_ad operation to vr_ad_ml_request", 
                        op, req);
        msg_started(MEDIUM, "VR_AD Mixed Language API: Pass to external", op);
        send_to_external$.transport(req, res);     
    
        result = res;
        msg_ended(MEDIUM, "VR_AD Mixed Language API: Pass to external", op);
    };
      
    
    private create_reg_op(d: vr_ad_ml_request) : REG vr_ad_operation is {

        var reg_op : REG'op_mode vr_ad_operation = new with {
            .source_location = source_location();;
        };
        
        // Get which register to access
        var vh := rf_manager.eval_exp_string(d.name_path);
            
        if vh != NULL {
            // Got the full (e) path of register to access
            var s : any_struct;
            s = vh.get_value().unsafe();
            if s is a vr_ad_reg (r) {
                var reg_to_access : typeof(r) = new;
                reg_to_access = r.copy();
                reg_to_access.copy_static_info(r);
                reg_op.reg = reg_to_access;
                reg_op.static_item = r;       
                
                for each (pf) in r.get_parents() {
                    for each (m) in sys.vr_ad_tlm_if.all_maps {
                        if m.reg_file_list.has (it == pf) {
                            reg_op.address = r.get_abs_addr(m);
                            break;
                        };
                    };
                };
 
            } else {
                error(d.name_path, " is not a register");
            };
        } else {
            // Got the kind of the reg file anf register to access
            // Find its instance
            var names := str_split(d.name_path, " ");
            if names.size() != 2 {
                error_reg_input();
            };
            var file_kind := names[0];
            var reg_kind := names[1];
            
            for each in all_reg_files {
                if it.kind.to_string() == file_kind {
                    var r := it.get_reg_by_kind(reg_kind.as_a(vr_ad_reg_kind));
                    if r == NULL {
                        error_reg_input();
                    };
                    var reg_to_access : typeof(r) = new;
                    reg_to_access = r.copy();
                    reg_to_access.copy_static_info(r);
                    reg_op.reg = reg_to_access;
                    reg_op.static_item = r;
                    for each (pf) in r.get_parents() {
                        for each (m) in sys.vr_ad_tlm_if.all_maps {
                            if m.reg_file_list.has (it == pf) {
                                reg_op.address = r.get_abs_addr(m);
                                break;
                            };
                        };
                    };
                    break;
                };
            };
        }; 
        
        if reg_op.reg == NULL {
            error_reg_input();
        };
        
        var data : vr_ad_data_t;
        
        if reg_op.reg == NULL {
            error("VR_AD Mixed Language api: Could not find a register with path or kind of ",
                  d.name_path );
        };
        unpack(packing.low, d.data, data);
        reg_op.reg.write_reg_rawval(data);
        reg_op.direction = d.direction;
        
        result = reg_op;
    };
    
        
    error_reg_input() is {
        error(append(
            "name_path for executing a register read/write should contain either full e path of the register, ",
            "e.g - \"sys.env.reg_file.reg_0\",",
            "or name (kind) of the register file and kind (name) of the register,",
            "e.g - \"AHB_REGS REG_3\""));    
    };
    
    connect_ports() is also {
        
        // If not assigned by user - pick a sequence_driver
       
        // List of all units instantiated under classes of other language 
        // (and not under sys)
        var all_roots := get_all_units(parent_component_proxy);

        for each vr_ad_sequence_driver starting from sys {            
            driver = it;
            break;
        };
        
        if driver == NULL {
            for each (root) in all_roots {
               for each vr_ad_sequence_driver starting from root {            
                   driver = it;
                   break;
               };
            };
        };

        for each vr_ad_map starting from sys {
            all_maps.add(it);
        };
        for each (root) in all_roots {
            for each vr_ad_map starting from root {
                all_maps.add(it);
            };
        }; 
        
        for each vr_ad_reg_file starting from sys {
            all_reg_files.add(it);
        };
        for each (root) in all_roots {
            for each vr_ad_reg_file starting from root {
                all_reg_files.add(it);
            };
        };
    };
    
};



// Proxy to an external seq-er
//
sequence vr_ad_proxy_to_external using created_driver = vr_ad_proxy_driver;

extend vr_ad_proxy_driver {
    event clock is only cycle @sys.any;
    keep gen_and_start_main == FALSE;
    vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is {
        var res : vr_ad_ml_response = sys.vr_ad_tlm_if.send_to_external_i(op);
        result = res.data;
        
        check that res.res == VR_AD_ACCESS_OK else
          dut_error("VR_AD Passing request to external - failed with error ", res.res);
                
        if op is a REG vr_ad_operation (r) {
            result.resize(r.reg.get_size(), TRUE, 0 , TRUE);
        };

        if op.direction == READ {
            message(MEDIUM, "VR_AD Mixed Language api: read", 
                    " address ", op.address, " the data ", result);
        } else {
            message(MEDIUM, "VR_AD Mixed Language api: write", 
                    " address ", op.address, " the data ", op.get_lob_data());
        };
    };
};



extend sys {
    vr_ad_tlm_if : vr_ad_tlm_if is instance;
};
'>



