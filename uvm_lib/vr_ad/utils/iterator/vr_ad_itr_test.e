~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
File name   : vr_ad_itr_test.e

Title       : Iterator utility example

Created     : 2004

Description : This file shows how you can use the iterator utility for:
              o Creating a report
              o Implementing a "fetch()"
              o building a compare_mask list

Notes       :
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Copyright (c) 2003 Cadence Design Systems,Inc.All rights reserved worldwide
(Acquired from Verisity Design,Inc.,2005).
Please refer to the terms and conditions in $IPCM_HOME

~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
<'
import vr_ad/examples/vr_ad_mult_regs;
import vr_ad_reg_iterator;

extend ex_c_bus_env {
    finalize() is also {
       var reg_itr := addr_map.get_reg_iterator();
       // Print a report
       out("Registers Report:");
       out("=================");
       for {reg_itr.go_addr(0x100);reg_itr.get_reg() != NULL;reg_itr.go_next()} {
          out(reg_itr.get_addr(),": ",reg_itr.get_reg(), ", size: ",
          reg_itr.get_reg().get_size());
       };
       
       
       
       // Implement fetch()
       out("Implementing Fetch:");
       out("===================");
       var fetch_list : list of byte;
       var pad_list  : list of byte;
       var last_addr : vr_ad_addr_t = 0x100;
       var last_reg  : vr_ad_reg;
       var resize_val : uint;
       for {reg_itr.go_addr(0x100);reg_itr.get_addr() < 0x150;reg_itr.go_next()} {
          resize_val = (reg_itr.get_addr() - last_addr) * reg_itr.get_width() -
               (last_reg != NULL ? last_reg.get_size() : 0);
          pad_list.resize(resize_val);
          fetch_list.add(pad_list);
          fetch_list.add(pack(packing.low,reg_itr.get_reg().read_reg_val())[
          0..reg_itr.get_reg().get_size()-1]);
          last_addr = reg_itr.get_addr();
          last_reg  = reg_itr.get_reg();
       };
       print fetch_list;
       print addr_map.fetch(0x100,20);
       
       // Get compare mask list
       out("Get compare mask:");
       out("=================");
       out(my_get_compare_mask(0x100,8));
       out(my_get_compare_mask(0x101,7));
       out(my_get_compare_mask(0x102,6));
       out(my_get_compare_mask(0x102,4));
       out(my_get_compare_mask(0x103,3));
    };
   
   my_get_compare_mask(addr : vr_ad_addr_t, size : vr_ad_addr_t) : list of byte is {
      var pad_list  : list of byte;
      var last_addr : vr_ad_addr_t = addr;
      var last_reg  : vr_ad_reg;
      var resize_val : uint;
      
      var first_byte : uint;
      var last_byte  : uint;

      var reg_itr := addr_map.get_reg_iterator();
      
      for {reg_itr.go_addr(addr);reg_itr.get_addr() < (addr+size)/reg_itr.get_width();reg_itr.go_next()} {
           
        if reg_itr.get_addr() > addr {
           resize_val = (reg_itr.get_addr() - last_addr) * reg_itr.get_width() -
           (last_reg != NULL ? last_reg.get_size() : 0);
           pad_list.resize(resize_val);
           result.add(pad_list);
           first_byte = 0;
        } else {
           first_byte = (addr - reg_itr.get_addr()) * reg_itr.get_width();
        };
        last_byte = min(reg_itr.get_reg().get_size(),first_byte+size-result.size()) - 1;
         
        result.add(pack(packing.low,
         reg_itr.get_reg().static_info.compare_mask)[first_byte..last_byte]);
           
        last_addr = reg_itr.get_addr();
        last_reg  = reg_itr.get_reg();
       };
   };
};

extend vr_ad_reg {
   set_static_info() is also {
      static_info.compare_mask = 0xaabbccdd;
   };
};

'>