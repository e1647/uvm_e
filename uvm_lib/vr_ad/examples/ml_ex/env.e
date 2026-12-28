~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : env.e

Title       : TLM2 interface demo 

Created     : 2014

Description : This file contains a small sample verificaiton environment.
  
              Imeplemnting registers model, to be used by SV environment
  
Notes       :
// ----------------------------------------------------------------------------
  

<'
 define      VR_AD_DATA_WIDTH          64;

import uvm_e/e/uvm_e_top;
import vr_ad/e/vr_ad_top;
'>



"opening" the vr_ad for external:

<'
extend vr_ad_tlm_if {
    connect_ports() is also {
        // allow monitoring from external
        do_bind(get_mem_data, external);
        do_bind(get_reg_value, external);
        
        // allow getting requests from external to perform read/write
        do_bind(rw_mem_data, external);
        do_bind(rw_reg_value, external);
    };
};
'>


the registers model:

<'

extend vr_ad_reg_file_kind : [SAMPLE];

// Defining the register file and the maps
//

reg_def  REG_0  SAMPLE  0 { 
   reg_fld data       : uint(bits:8) : RW : 0x13 : cov;
};

reg_def  REG_1  SAMPLE  8 { 
   reg_fld dest       : uint(bits:64) : RW : 0x1a2b3c4d5e6f7a8b; 
};

reg_def  REG_2 { 
   reg_fld addr        : uint(bits:16) : RW : 0x3456; // bits [31:16]
   reg_fld data        : uint(bits:16) : RW : 0x789a; // bits [15:0]
};


extend SAMPLE vr_ad_reg_file {
    regs_2[2] : list of REG_2 vr_ad_reg;
    
    keep soft size == 256;
    post_generate() is also {
        for each in regs_2 {
            add_with_offset(124 + index*64, it);
        };
    };
};

extend vr_ad_map_kind : [ONE, TWO];

unit env {
    addr_map1 : ONE vr_ad_map;
    reg_file1 : SAMPLE vr_ad_reg_file;
    reg_file2 : SAMPLE vr_ad_reg_file;
    mem1 : vr_ad_mem;
       keep mem1.size == 1000;
    mem2 : vr_ad_mem;
       keep mem2.size == 1000;
    
    addr_map2  : TWO vr_ad_map;
    mem3 : vr_ad_mem;
       keep mem3.size == 1000;

    reg_driver: vr_ad_sequence_driver is instance;
       keep reg_driver.addr_map == value(addr_map1);
    
    post_generate() is also {
        set_config(print, radix, hex);

        reg_file1.reset();
        reg_file2.reset();
        addr_map1.add_with_offset(0, mem1);
        addr_map1.add_with_offset(1024, reg_file1);
        addr_map1.add_with_offset(3000, mem1);
        addr_map1.add_with_offset(5012, reg_file2);
        
        addr_map2.add_with_offset(0, mem3);    
    };
    
    
    // To simplify the environment - focusing on information passing between lanugages - 
    // no DUT. Initiate the e registers model
    run() is also {
        mem1.update(0,   {0xa;0xa;0xa;0xa}, {});
        mem1.update(120, {0xa}, {});
        mem1.update(200, {0xa}, {});
        mem3.update(100, {0x01;0x02;0x03;0x04}, {});
        mem3.update(120, {0xd}, {});
        mem3.update(200, {0xd}, {});
    };
};


// Defining BFM drive
struct my_trans like any_sequence_item {
    %address : uint;
};
sequence my_seq using item = my_trans, created_driver = my_driver;
extend my_driver {
   // to get cycles running ...
    sig_clock : in simple_port of bit is instance;
    event clock is only change(sig_clock$) @sim;
    keep agent() == "NCSV"; 
    keep sig_clock.hdl_path() == "~/svtop/clk";
    
    // "faked" BFM - instead of accessing the DUT, access the e model.
    vr_ad_execute_op(op : vr_ad_operation) : list of byte  @clock is {
        msg_info(LOW, append("my_driver handling the requested ", op.direction, " DUT ", op.op_mode)); 
        wait [10] * cycle;
        // if op is a MEM'op_mode vr_ad_operation (m) {
        if op.direction == READ {
            result = sys.env.addr_map1.fetch(op.address, 8);
        } else {
            sys.env.addr_map1.update(op.address, pack(packing.low, op.get_data()), {});
        };        
    };
};
extend MAIN my_seq {
    keep count == 0;
};
extend env {
    driver : my_driver is instance;
    keep soft reg_driver.default_bfm_sd == driver;
};

extend sys {
    env : env is instance;
    
    // just to make sure something happens
    run() is also {
        start dummy_test();
    };
    
    dummy_test()@any is {
        raise_objection(TEST_DONE);
        wait [400] * cycle;
        drop_objection(TEST_DONE);
    };

};


'>
