/*-------------------------------------------------------------------------  
File name   : my_test.e 
Title       : Faked bugs
Project     : Debugging vr_ad 
Created     : 2015
Description : Creating "bugs" in vr_ad code, for demontration of how 
              can be debugged with INDAGO

              imitate two bugs :
  
              1) bug in implementation of 
                 get_field_write_data_according_to_policy -
                 results with a false DUT error of - compare and update - 
                 assumes R only field to be writable
  
              2) user code expects wrong value, hence reports a false DUT error
  
       Usage example:

         (VR_AD_DBG defined to vr_ad/utils/debug)

         irun $VR_AD_DBG/my_dut.v $VR_AD_DBG/my_test.e -sncompargs -enable_DAC -snprerun "ida_probe -flow -log -f=$VR_AD_DBG/vr_ad_indago_probe_opts"

  
          indago
  
  
  
<'
import vr_ad/e/vr_ad_top;

extend R'fld_mask vr_ad_reg_field_info {
    get_field_write_data_according_to_policy(
        read_data:vr_ad_data_t,
        ndata:vr_ad_data_t):vr_ad_data_t is only {
        // this is a bug... we write a R field
        return ndata;
    };
};



extend vr_ad_reg_file_kind : [TEST_REG];

extend TEST_REG vr_ad_reg_file {
  keep size == 40;
  keep addressing_width_in_bytes == 4;
  keep packing_mode == packing.high;
};


reg_def TEST_R TEST_REG 0x0 {
    reg_fld data  : uint (bits : 8) :  R : 1 : cov;
};
reg_def TEST_RW TEST_REG 0x8 {
    reg_fld data  : uint (bits : 8) :  R : 1 : cov;
};




//// The "bus"
struct dummy_item like any_sequence_item {};

sequence dummy_sequence using 
    item = dummy_item,
    created_driver = dummy_driver;

extend dummy_driver {
    !map : vr_ad_map;
    
    keep hdl_path() == "dut_evc_demo";
    sig_clock : in simple_port of bit is instance;
    keep bind (sig_clock, external);
    keep sig_clock.hdl_path() == "dut_clock";
    event clock is only rise(sig_clock$) @sim;
    
    vr_ad_execute_op(op_item : vr_ad_operation) : list of byte  @clock is only {
        wait;
        
        if op_item.direction == READ {
            if op_item is a REG vr_ad_operation {
                if op_item.address == 0 {
                    result.add('test_r');
                } else {
                    result.add('test_rw');                    
                };
            };
            
            // check the read data, compare to the shadow model
            compute map.compare_and_update(op_item.address, result);

        } else {
            if op_item is a REG vr_ad_operation {
                if op_item.address == 0 {
                   // non writable;
                } else {
                    'test_rw' = op_item.get_data();                    
                };
                // update the shadow model
                map.update(op_item.address, op_item.get_lob_data(), {});
            };
        };      
    };
};

    
// Instantiate register files into their parent maps.

unit env {
    map        : vr_ad_map;
    reg_file   : TEST_REG vr_ad_reg_file;
    dummy_driver : dummy_driver is instance;

    rsd      : vr_ad_sequence_driver is instance;
     keep soft rsd.addr_map == map;
     keep soft rsd.default_bfm_sd == dummy_driver;

    post_generate() is also {
        map.add_with_offset(0x0, reg_file);
        dummy_driver.map = map;
        reg_file.reset();
    };
};


extend MAIN vr_ad_sequence {
    r_reg  : TEST_R vr_ad_reg;
    rw_reg : TEST_RW vr_ad_reg;
    
    body() @driver.clock is only {
        // scenario #1:
        // write the r register
        write_reg r_reg {.data == 4};
        // read the r register
        read_reg r_reg;
        // error expected, becuase the bug we put to the vr_ad above - wrote a R field
        
        // scenario #2:
        // write the RW reg
        write_reg rw_reg {.data == 7};
        // read the RW reg
        read_reg rw_reg;
        // check its value, but have false assumption
        check that rw_reg.get_cur_value() == 6;
    };
};

extend sys {
    env : env is instance;
    
};
'>
