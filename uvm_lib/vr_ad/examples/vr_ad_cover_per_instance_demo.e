~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_cover_per_instance_demo.e

Title       : vr_ad cover per instance demo

Created     : 2015

Description :   Demonstare vr_ad coverage per instance 
  
  
     For seeing coverage information for each register file, we use the vr_ad_cov_tool.
  

     Creating the per-instance code:
  
         specman -c 'load vr_ad/examples/vr_ad_cover_per_instance_demo; load vr_ad/utils/reg_file_cov/vr_ad_cov_tool; gen; vr_ad_create_reg_files_cov("demo_reg_file_cover.e")'
  
    
     Running the demo, viewing per-instance information:
  
        specman -c 'load vr_ad/examples/vr_ad_cover_per_instance_demo; load vr_ad/examples/demo_reg_file_cover; test'
  
        Open IMC, and view the types
  
  
  
  
<'

import vr_ad/e/vr_ad_top;

extend vr_ad_map_kind : [TEST];

// Register file = TEST_REG_FILE
extend vr_ad_reg_file_kind : [TEST_REG_FILE];

extend TEST_REG_FILE vr_ad_reg_file {
    keep size == 40;
    keep addressing_width_in_bytes == 4;
    keep packing_mode == packing.high;
};

type vr_ad_demo_type : [A = 0, B = 1, C = 2] (bits : 4);



// cov_rw : collect coverage on all accesses, and cross by direction - 
//             : READ/WRITE will get different values
reg_def TEST_COV_RW TEST_REG_FILE 0x0 {
    reg_fld frw : vr_ad_demo_type : RW : A : cov_rw;
};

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
    env1 : env is instance;
    env2 : env is instance;
    
    trying() @any is {
        raise_objection(TEST_DONE);
       
        var a : list of byte;
        
        // Write all posibble values to the first 4 registers of env1.
        // env1 : WRITE fully covered. READ not covered
        
        // Write once to the first 4 registers of env1.
        // env1 : WRITE 33%  covered. READ not covered
        
        env1.map.update(0, {0}, {});  
        env1.map.update(0, {1}, {});  
        env1.map.update(0, {2}, {});  
        
        env2.map.update(0, {1}, {});  
          
        wait [10] * cycle;        
        
        drop_objection(TEST_DONE);
    };
    
    run() is also {
        start trying();
    };
};
'>


>