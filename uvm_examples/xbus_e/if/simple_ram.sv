/*-------------------------------------------------------------------------
File name   : simple_ram.sv
Title       : Simple RAM model
Project     : XBus UVC
Developers  : 
Created     : 
Description :
Notes       :  
---------------------------------------------------------------------------
Copyright (c) 2005-2006 Cadence Design Systems, Inc.
All rights reserved worldwide.
Please refer to the terms and conditions in $IPCM_HOME.
-------------------------------------------------------------------------*/



module simple_ram();

   import xbus_defines_pkg::*;

   parameter NON_INITIALIZED_VALUE = 0;
   parameter READ_DELAY_IN_TIME_UNITS = 0;
   parameter WRITE_DELAY_IN_TIME_UNITS = 0;
   
   
   // Using associative array as sparse memory
   xbus_data_t mem[integer];
   
   

   task automatic read(input integer address,
                       output xbus_data_t  data);

      repeat (READ_DELAY_IN_TIME_UNITS) #1;
      if ( mem.exists(address) )
	data = mem[address];
      else
	data = NON_INITIALIZED_VALUE;      
   endtask
   
   task automatic write(input integer         address,
                        input xbus_data_t  data);
     
      repeat (WRITE_DELAY_IN_TIME_UNITS) #1;
      mem[address] = data;
   endtask

   
endmodule





