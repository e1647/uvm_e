~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_coverage_demo.e

Title       : vr_ad coverage demo

Created     : 2015

Description :   Demonstare vr_ad coverage capabilities
  
  1) reg_fld, defining fields with the various covergae options:
    
      cov_r  : collect coverage only on READ accesses
      cov_w  : collect coverage only on WRITE  accesses
      cov_rw : collect coverage on all accesses, and cross by direction - 
             : READ/WRITE will get different values
      cov    : collect coverage on all accesses
  

  2) Coverage at different timings:
  
     There are three optional coverage group:
        - reg_access group, based on the reg_access event, which is emitted by 
          update/fetch BEFORE applying masks. 
          This coverage group reflects that value seen on the bus.
    
       - reg_updated_cover group, based on the reg_updated event, which is 
         emitted AFTER applying the masks. 
         This coverage group reflects the values of the register after the access.
  
       - The user_defined_reg_cover group, based on the event user_defined_reg_cover.
         This event is not emitted by vr_ad, it is for user to emit as applicable.
         To enable the user defined coverage collection, we define VR_AD_USER_TIMED_COVER
         before loading vr_ad
  
  3) Coverage per instance
  
       See vr_ad/examples/vr_ad_cover_per_instance_demo.e  
  
  
<'
// enable the user defined coverage
#define VR_AD_USER_TIMED_COVER;
import vr_ad/e/vr_ad_top;

extend vr_ad_map_kind : [TEST];

// Register file = TEST_REG_FILE
extend vr_ad_reg_file_kind : [TEST_REG_FILE];

extend TEST_REG_FILE vr_ad_reg_file {
    keep size == 400;
    keep addressing_width_in_bytes == 4;
    keep packing_mode == packing.high;
};

type vr_ad_demo_type : [A = 0, B = 1, C = 2] (bits : 4);

// 1) 
//
// The various types of coverage:
//

// cov_r  : collect coverage only on READ accesses
reg_def TEST_COV_R TEST_REG_FILE 0x0 {
    reg_fld fr  : vr_ad_demo_type : RW : A : cov_r;
};

// cov_w  : collect coverage only on WRITE  accesses
reg_def TEST_COV_W TEST_REG_FILE 0x4 {
    reg_fld fw  : vr_ad_demo_type : RW : A : cov_w;
};

// cov_rw : collect coverage on all accesses, and cross by direction - 
//             : READ/WRITE will get different values
reg_def TEST_COV_RW TEST_REG_FILE 0x8 {
    reg_fld frw : vr_ad_demo_type : RW : A : cov_rw;
};

// cov    : collect coverage on all accesses
reg_def TEST_COV TEST_REG_FILE 0xc {
    reg_fld f   : vr_ad_demo_type : RW : A : cov;
};


// 2)
//
// Coverage at different timing
//
extend vr_ad_reg {
    // after every access to the register, change the value of the register
    on reg_access {
        start user_defined_update();
    };
    // by default - the postponed update does not change the register value
    user_defined_update() @sys.any is {
        wait [5] * cycle;
        emit user_defined_reg_cover;
    };
};

// The register is to clear after read.
// Cover group reg_access, collected BEFORE applying the masks, will show
// different data than the cover group reg_updated_cover.
// For demonstration purposes - we change the value of the register few cycles after
// the update, and then - emit the user_define_reg_cover.

reg_def TEST_TIMING TEST_REG_FILE 0x10 {
    reg_fld frc : vr_ad_demo_type : RC : A : cov;
    
    
    // change register value (in the e model, not the DUT), and collect coverage.
    // in real environment, we might want to change according to other registers values, etc.
    // here - we just change to 0xf
    user_defined_update() @sys.any is only {
        wait [5] * cycle;
        
        frc = C;
        emit user_defined_reg_cover;
    };
};




// Instantiate register files into their parent maps.

unit env {
    map      : TEST vr_ad_map;
    reg_file : TEST_REG_FILE vr_ad_reg_file;
    
    
  post_generate() is also {
      map.add_with_offset(0x0, reg_file);
      reg_file.reset();
      set_config(print, radix, hex);
  };

};


extend sys {
    env : env is instance;
    
    trying() @any is {
        raise_objection(TEST_DONE);
       
        var a : list of byte;
        
        // Write all posibble values to the first 4 register.
        // WRITE fully covered. READ not covered
        
    
        for i from 0 to 3 {
            wait [10] * cycle;
            
            env.map.update(i * 4, {0}, {});  
            env.map.update(i * 4, {1}, {});  
            env.map.update(i * 4, {2}, {});  
            
            wait [10] * cycle;
        };
        
        // The TEST_TIMING register is cleared after READ, and after few cycles - its value is 
        // chanegd manually to C.
        // We expect to see difference between the 3 coverage group:
        // reg_access - fully covered
        // reg_updated - only 0 (after clear)
        // user_defined - only C (value set, right before user_defined_cover collected)

        var d : list of byte;
        
        for i from 0 to 2 {
            wait [20] * cycle;            
            env.map.update(0x10, {i}, {});  
            wait [20] * cycle;            
        
            d = env.map.fetch(0x16, 1);
        };     
        
        
        wait [10] * cycle;        
        
        drop_objection(TEST_DONE);
    };
    
    run() is also {
        start trying();
    };
};
'>


