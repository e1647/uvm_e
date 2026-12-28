 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_mask_backdoor.e
            :
Title       : Using read/write masks in backdoor access
            :
Modified    : 2015, making the RSD a Testflow domain

            :
Description : This examples shows backdoor access with and without the
            : read/write mask
  
              Using split - some fields do not have backdoor path
              check that they are not updated per write (efrat)
  
              Defining the RSD as using Testflow
            :
Notes       :
--------------------------------------------------------------------------- 
//------------------------------------------------------------------------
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
   
<'
#define VR_AD_RSD_IS_A_TESTFLOW_SEQER;

import vr_ad/e/vr_ad_top;


// Define the two registers

reg_def EX_REG1 EX_FILE 0x0 { 
    reg_fld f1  : uint (bits : 4): R    : 0;  // Read only
    reg_fld f2  : uint (bits : 7);
    reg_fld f3  : uint (bits : 1): RW1C : 0;  // Writing 1 clears

    set_static_info() is also {
        out("i am called!!! ", me);
        
        set_backdoor_path("~/vr_ad_top/r1");
       set_backdoor_auto_update(TRUE);
        print me;
        print me.backdoor_auto_update;
    };
};


reg_def EX_REG2 EX_FILE 0x4 { 
    reg_fld f1  : uint (bits : 1)  : RW : 0x1;     // Read - Write
    reg_fld f2  : uint (bits : 15) : W  : 0x7fff;  // Write only

    set_static_info() is also {
        set_backdoor_path("~/vr_ad_top/r2");
       set_backdoor_auto_update(TRUE);
    };
};

reg_def EX_REG3 EX_FILE 0x8 { 
   reg_fld f1     : uint(bits:4) : RW : 0 ; // no path, always written
   reg_fld f2     : uint(bits:4) : R :  0;// has path, write when ignore mask
   reg_fld f3     : uint(bits:4) : W :  0; // has path, always written
   reg_fld f4     : uint(bits:4) : RW : 0; // no path, never write
   
   // Set hdl path for each register field
   set_static_info() is also {
      set_field_backdoor_path("f2","~/vr_ad_top/f1");
      set_field_backdoor_path("f3","~/vr_ad_top/f2");
   };
};
reg_def EX_REG4 EX_FILE 0xc { 
    reg_fld f1     : uint(bits:4) : RW : 0 ; // no path, never write
   reg_fld f2     : uint(bits:4) : R :   0;  // has path, write only when ignore mask
   reg_fld f3     : uint(bits:4) : W :   0;  // no path, never write
   reg_fld f4     : uint(bits:4) : RW :  0; // has path, always written
   
   // Set hdl path for each register field
   set_static_info() is also {
      set_field_backdoor_path("f2","~/vr_ad_top/f3");
      set_field_backdoor_path("f4","~/vr_ad_top/f4");
   };
};



extend vr_ad_reg_file_kind : [EX_FILE];
extend EX_FILE vr_ad_reg_file {
   keep size == 256;
   keep addressing_width_in_bytes == 2;
};

extend sys {
   c_bus : ex_c_bus_env is instance;
};

unit ex_c_bus_env {
   reg_file : EX_FILE vr_ad_reg_file;
   addr_map : vr_ad_map;
   rsd : vr_ad_sequence_driver is instance;
       keep soft rsd.addr_map == addr_map;
   
   event clock is rise('~/vr_ad_top/vr_ad_clk')@sim;
   
   connect_pointers() is also {      
      // Add reg file to the address map
      addr_map.add_with_offset(0x0,reg_file);
    };
};

extend vr_ad_sequence_kind : [EX_READ];
extend EX_READ vr_ad_sequence {
    !r1_write : EX_REG1 vr_ad_reg;
    !r3_write : EX_REG3 vr_ad_reg;
    !r4_write : EX_REG4 vr_ad_reg;

    keep backdoor == TRUE;
    
    body() @driver.clock is only {
        sys.c_bus.reg_file.reset();

        write_reg r1_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0x1; 
        };
        wait cycle;
        
        
        if mask_backdoor {
            out("\nWrote to register r1, mask_backdoor set - consider masks : ");

            out("\nWrote to register r1, with mask_backdoor : ");
            out("    f1 : wrote 0xf  to R field,      ",
                "expected value - 0x0.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1);
            out("    f2 : wrote 0xf  to RW field,     ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2);
            out("    f3 : wrote 1 to RW1C field,      ",
                "expected value - 0x0.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3, "\n");
            
            // Some automatic checks:
            check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1 == 0;
            check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2 == 0xf;
            check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3 == 0x0;
            
        } else {
            out("\nWrote to register r1, backdoor default mode - ignore masks : ");
            out("    f1 : wrote 0xf, ignoring mask,   ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1);
            out("    f2 : wrote 0xf, ignoring mask,   ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2);
            out("    f3 : wrote 1, ignoring mask,     ",
                "expected value - 0x1.  Value -  ",
                me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3, "\n");
        }; 
        
        wait cycle;
        
        ///        ====================================
        // split regs
        
        out("\n\n ====== split ===== ");
        out("\nWrite to register r3, SPLIT, mask_backdoor set - consider masks : ", mask_backdoor);
        write_reg r3_write val 0xffff;
        wait cycle;
        
        check_r3(mask_backdoor);

        wait cycle;
        
        out("\nWrite to register r4, SPLIT, mask_backdoor set - consider masks : ", mask_backdoor);
        write_reg r4_write val 0xffff;
        wait cycle;
        
        check_r4(mask_backdoor);

        wait cycle;
        sys.c_bus.reg_file.reset();

        out("\n\n ====== split ===== ");
        out("\nWrite to register r3, SPLIT, mask_backdoor set - consider masks : ", mask_backdoor);
        write_reg r3_write keeping {
            .f1 == 0xf;
            .f2 == 0xf;
            .f3 == 0xf;
            .f4 == 0xf;
        };
        wait cycle;
        
        check_r3(mask_backdoor);

        wait cycle;
        
        out("\nWrite to register r4, SPLIT, mask_backdoor set - consider masks : ", mask_backdoor);
        write_reg r4_write val 0xffff;
        write_reg r4_write keeping {
            .f1 == 0xf;
            .f2 == 0xf;
            .f3 == 0xf;
            .f4 == 0xf;
        };
        wait cycle;
        
        check_r4(mask_backdoor);

        wait cycle;

        
        
        
        
        
        /// ==================================================
          
             
       
    };
};

extend vr_ad_sequence {
    
    check_r3(mask_backdoor : bool) is {
        if mask_backdoor {
            
            out("\nWrote to register r3, with mask_backdoor : ");
            out("    f1 : wrote 0xf  to RW field, no path      ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f1);
            out("    f2 : wrote 0xf  to R field, use mask    ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f2);
            out("    f3 : wrote f to W field,      ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f3);
            out("    f4 : wrote 0xf  to RW field,      ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f4);
            
            // Some automatic checks:
            /// with mask - only W fields 
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f1 == 0;
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f2 == 0;
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f3 == 0xf;
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f4 == 0;  

        } else {
            out("\nWrote to register r3, backdoor default mode - ignore masks : ");
            out("    f1 : wrote 0xf  to RW field,  no path    ",
                "expected value - 0  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f1);
            out("    f2 : wrote 0xf  to R field, ignore masks    ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f2);
            out("    f3 : wrote f to W field,      ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f3);
            out("    f4 : wrote 0xf  to RW field,      ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f4);
            
            // Some automatic checks:
            /// ignore masks - all to be wrriten
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f1 == 0;
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f2 == 0xf;
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f3 == 0xf;  
            check that me.driver.addr_map.reg_list[2].as_a(EX_REG3 vr_ad_reg).f4 == 0;  
            out("====== split ===== \n");
        };
        sys.c_bus.reg_file.reset();
   };
    
    
    check_r4(mask_backdoor : bool) is {
        if mask_backdoor {
            
            out("\nWrote to register r4, with mask_backdoor : ");
            out("    f1 : wrote 0xf  to non path field,      ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f1);
            out("    f2 : wrote 0xf  to R field,     ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f2);
            out("    f3 : wrote f to W non path field,      ",
                "expected value - 0x0.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f3);
            out("    f4 : wrote 0xf  to RW path field,      ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f4);
            
            // Some automatic checks:
            /// with mask - only W fields 
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f1 == 0;
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f2 == 0;
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f3 == 0;
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f4 == 0xf;  

        } else {
            out("\nWrote to register r4, backdoor default mode - ignore masks : ");
            out("    f1 : wrote 0xf  to RW non path field,      ",
                "expected value - 0.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f1);
            out("    f2 : wrote 0xf  to R field,     ",
                "expected value - 0xf  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f2);
            out("    f3 : wrote f to W non path field,      ",
                "expected value - 0x0.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f3);
            out("    f4 : wrote 0xf  to RW field,      ",
                "expected value - 0xf.  Value -  ",
                me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f4);
            
            // Some automatic checks:
            /// ignore masks - all to be wrriten
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f1 == 0;
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f2 == 0xf;
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f3 == 0;  
            check that me.driver.addr_map.reg_list[3].as_a(EX_REG4 vr_ad_reg).f4 == 0xf;  
            out("====== split ===== \n");
        };     
        sys.c_bus.reg_file.reset();
    };
};


// For sake of example - do the scenario in several phases
extend MAIN vr_ad_sequence {   
    keep soft prevent_test_done;
};


extend MAIN RESET vr_ad_sequence {   
    !r1_write : EX_REG1 vr_ad_reg;

    body() @driver.clock is only {
        // Not using the mask flag - default behavior - masks are ignored
        write_reg {.backdoor; } r1_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0x1; 
        };
        wait cycle;
                
        out("\nWrote to register r1, backdoor default mode - ignore masks : ");
        out("    f1 : wrote 0xf, ignoring mask,   expected value - 0xf.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1);
        out("    f2 : wrote 0xf, ignoring mask,   expected value - 0xf.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2);
        out("    f3 : wrote 1, ignoring mask,     expected value - 0x1.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3, "\n");   

        me.driver.addr_map.reg_list[0].reset();
        sys.c_bus.reg_file.reset();
        wait cycle;
    };
};
    
extend MAIN INIT_DUT vr_ad_sequence {   
    !r1_write : EX_REG1 vr_ad_reg;

    body() @driver.clock is only {
        write_reg {.backdoor; .mask_backdoor } r1_write keeping {
            .f1 == 0xf;  // Read only field - expected not to change
            .f2 == 0xf;  // normal field
            .f3 == 1;    // RW1C field, expected to clear after write 1
        };
        wait cycle;
       
        out("\nWrote to register r1, with mask_backdoor : ");
        out("    f1 : wrote 0xf  to R field,      expected value - 0x0.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1);
        out("    f2 : wrote 0xf  to RW field,     expected value - 0xf.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2);
        out("    f3 : wrote 1 to RW1C field,      expected value - 0x0.  Value -  ",
            me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3, "\n");  
        
         // Some automatic checks:
        check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f1 == 0;
        check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f2 == 0xf;
        check that me.driver.addr_map.reg_list[0].as_a(EX_REG1 vr_ad_reg).f3 == 0x0;
    
        me.driver.addr_map.reg_list[0].reset();
        wait cycle;
    };
};
    
extend INIT_LINK MAIN vr_ad_sequence {   
    !r3_write : EX_REG3 vr_ad_reg;
    body() @driver.clock is only {
        // ==== the split regs
        
        out("R3, ignore mask");
        write_reg {.backdoor; } r3_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0xf; 
            .f4 == 0xf; 
        };
        check_r3(FALSE);
        wait cycle;

        out("R3, use mask");
        write_reg {.backdoor; .mask_backdoor } r3_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0xf; 
            .f4 == 0xf; 
        };
        check_r3(TRUE);
        wait cycle;
        
         out("R3, ignore mask");
        write_reg {.backdoor; } r3_write val 0xffff;
         
        check_r3(FALSE);
        wait cycle;

        out("R3, use mask");
        write_reg {.backdoor; .mask_backdoor } r3_write val 0xffff;
        
       
        check_r3(TRUE);
        wait cycle;
    };
};
    
extend MAIN MAIN_TEST vr_ad_sequence {   
    !r4_write : EX_REG4 vr_ad_reg;
    body() @driver.clock is only {
   out("R4, ignore mask");
        write_reg {.backdoor; } r4_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0xf; 
            .f4 == 0xf; 
        };
        check_r4(FALSE);
        wait cycle;

        out("R4, use mask");
        write_reg {.backdoor; .mask_backdoor } r4_write keeping {
            .f1 == 0xf;  
            .f2 == 0xf;  
            .f3 == 0xf; 
            .f4 == 0xf; 
        };
        check_r4(TRUE);
        wait cycle;
        out("R4, ignore mask");
        write_reg {.backdoor; } r4_write val 0xffff;
         
        check_r4(FALSE);
        out("R4, use mask");
        write_reg {.backdoor; .mask_backdoor } r4_write val 0xffff;
        
       
        check_r4(TRUE);
        wait cycle;
    };
};
    

    
extend MAIN POST_TEST vr_ad_sequence {   
    !sub_seq  : EX_READ vr_ad_sequence;
    
    
    body() @driver.clock is only {
                     
        out("\n Calling sub sequence\n");
        
        // Sub seq - default (no masking in backdoor)
        do sub_seq;
        
        me.driver.addr_map.reg_list[0].reset();
        
        // Sub seq - use masks
        do sub_seq keeping {.mask_backdoor == TRUE};
    
    };
};

'>
<'
extend sys {

    setup() is also {
        -- Print in hexadecimal by default
        set_config(print, radix, hex);
    };
    
    post_generate() is also {
        specman("trace testflow ");
    };
};
'>
