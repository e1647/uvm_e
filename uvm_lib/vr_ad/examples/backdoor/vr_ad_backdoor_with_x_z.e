~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_backdoor_with_x_z.e

Title       : Backdoor Access of Registers in Mixed Designs

Created     : 2013

Description : 
   


Notes       :
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Copyright (c) 2003-2004 Cadence Design Systems,Inc.All rights reserved worldwide
(Acquired from Verisity Design,Inc.,2005).
Please refer to the terms and conditions in $IPCM_HOME

~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
   
<'
import vr_ad/e/vr_ad_top;

// Register
reg_def Z_REG MY_FILE 0x0 { 
   reg_fld data        : uint(bits:31);
};
reg_def R4_REG  MY_FILE 0x4 { 
   reg_fld data        : uint(bits:31);
};
reg_def R3_REG  MY_FILE 0x8 { 
   reg_fld data        : uint(bits:31);
};
reg_def X_REG  MY_FILE 0x10 { 
   reg_fld data        : uint(bits:31);
};

// Register file
extend vr_ad_reg_file_kind : [MY_FILE];
extend MY_FILE vr_ad_reg_file {
   keep size == 256;
   post_generate() is also {
       specman ("set check WARNING");
       
       r3_reg.set_backdoor_path("~/top/vrlg/r3");
       r4_reg.set_backdoor_path("~/top/vrlg/r4");
       x_reg.set_backdoor_path("~/top/vrlg/xor_out");
       z_reg.set_backdoor_path("~/top/vrlg/r5_z");
   };
};

// Dummy Unit
unit dummy_unit {  };

extend sys {
   u : ex_c_bus_env is instance;
   
   // Dummy unit for Verilog
   du1 : dummy_unit is instance;
       keep du1.agent() == "Verilog";
       keep du1.hdl_path() == "~/top/vrlg";
   // Dummy unit for VHDL
   du2 : dummy_unit is instance;
       keep du2.agent() == "VHDL";
       keep du2.hdl_path() == "~/top";
   
};

unit ex_c_bus_env {

   addr_map : vr_ad_map;
   rsd : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
   
   reg_file : MY_FILE vr_ad_reg_file;
   
   event clock is rise('~/top/vrlg/clk')@sim;
   
       keep hdl_path() == "~/top/vrlg";
       keep agent() == "Verilog";
   
  
   post_generate() is also {      
       reg_file.reset();
       // Add reg file to the address map
       addr_map.add_with_offset(0x1000000,reg_file);
       addr_map.set_xz_aware();
    };
};


extend  R4_REG vr_ad_reg {
    on x_value_read {
        //print me.get_x_bits() ;
        //print me.get_x_bits() & 0b0010;
        
        check that (me.get_x_bits() & 0xf) == 0  else
          dut_error(me, "bits [3:0] contain X value");
    
    };
};


extend MAIN vr_ad_sequence {   
    !r3_reg : R3_REG vr_ad_reg;
    !r4_reg : R4_REG vr_ad_reg;
    !x_reg  : X_REG vr_ad_reg;
    !z_reg  : Z_REG vr_ad_reg;
    
    keep backdoor == TRUE;
    
    body() @driver.clock is only {
        specman("set message HIGH");
        wait cycle; 
        wait cycle; 

        out("normal, expect real 0");
        read_reg r3_reg;
        wait cycle; 
        
        out("normal, expect real 1");
        read_reg r4_reg;
        wait cycle; 
        // out("expect to read z");
//         read_reg z_reg;
//         wait cycle; 
        
        out("expect to read x");
        read_reg x_reg;
        wait cycle;
      
      
       wait cycle;
        out("starting to mess around...");
        '~/top/vrlg/r3' = 31'b1111xxxx0000zzzz;
        
        wait cycle;
        read_reg r3_reg;
 
'>
       write_reg {.backdoor; .address == 0x1000004} ex_reg {
         .enable == FALSE;.cmd == 0xd
      };
      message(LOW, "Wrote (VHDL): ", ex_reg);
      wait cycle;
      
      read_reg {.backdoor; .address == 0x1000004} ex_reg;
      message(LOW, "Read (VHDL): ", ex_reg);
      check that ex_reg.cmd == 0xd;
<'      
       stop_run();
   };
};

extend vr_ad_reg {
    on x_value_read {
        print me.has_x_or_z();
        print me.get_x_bits();
        print me.get_z_bits();
    };
    
    on z_value_read {
        print me.has_x_or_z();
        print me.get_x_bits();
        print me.get_z_bits();
    };
};
'>
